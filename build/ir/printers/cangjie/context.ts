// Shared printing context for the Cangjie Typed IR printer: lexical scopes, variable types,
// per-method analyses (reassigned parameters, int->float widening) and statement preludes.

import { indentOf } from '../../printer.js';
import { walkIR } from '../../walk.js';
import { IR_FLOAT, isNullableType, unwrapNullable, type IRExpr, type IRMethod, type IRModule, type IRParam, type IRStmt, type IRType } from '../../types.js';
import { cjIdent, capitalizeCj, cjType, isAnyLike, isOptionCj, CANGJIE_BASE_PROPERTIES } from './types.js';

export interface CjVarBinding {
    /** Cangjie spelling, backticks included. */
    cjName: string;
    /** IR type as declared, after any int->float widening. */
    declType: IRType;
    declCj: string;
}

export interface CjParam {
    name: string;
    /** IR type seen inside the method body (`?Int64` for an omitted `since?: Int`). */
    type: IRType;
    cjType: string;
}

/**
 * Parameter declarations of callees living outside the printed module (base class, abstract API
 * class, parent exchange), keyed `<Class>.<method>` for an exact owner or `<method>` for any.
 * Cangjie `open` functions cannot carry defaults, so every omitted argument is materialised at the
 * call site and the printer needs the declaration's default value to do so.
 */
export type CjParamDefaults = ReadonlyMap<string, readonly IRParam[]>;

/** `ArrayList<T>` vs `ArrayList<?T>` (or the reverse): element-wise coercion bridges the two. */
function listElemNullableCompat(pc: string, ac: string): boolean {
    const norm = (s: string): string => (s.startsWith('?') ? s.slice(1) : s);
    const p = norm(pc);
    const a = norm(ac);
    if (!p.startsWith('ArrayList<') || !a.startsWith('ArrayList<')) return false;
    const pe = p.slice('ArrayList<'.length, -1);
    const ae = a.slice('ArrayList<'.length, -1);
    return pe === `?${ae}` || ae === `?${pe}`;
}

/**
 * One hand-written Cangjie overload: the exact parameter Cangjie types and return type the
 * runtime base declares. The driver scrapes them off `cangjie/src/exchange_base.cj`; the
 * printer prefers them over the IR's call-site signature wherever the two disagree (an IR
 * `number` types int or float per call site, an overload's nullability per picked overload —
 * the compiled call has to match the overload cjc actually resolves).
 */
export interface CjBaseSig {
    paramCjs: string[];
    retCj: string;
}

export type CjBaseSigs = ReadonlyMap<string, readonly CjBaseSig[]>;

export interface CjMethodSpec {
    name: string;
    isAsync: boolean;
    isStatic: boolean;
    params: CjParam[];
    /** Inner type for async methods (the `T` of `Future<T>`), otherwise the declared return type. */
    returnType: IRType;
    cjReturnType: string;
    /** Set when the body is moved into a private `*Core`: async methods and methods with reassigned params. */
    coreName?: string;
    /** Parameters reassigned in the body; they are aliased in the core (`name__arg`). */
    reassigned: Set<string>;
    /** Locals that are reassigned somewhere in the body (drive `let` vs `var`). */
    reassignedLocals: Set<string>;
}

/** Suffix of the hidden parameter name a core uses for a reassigned argument. */
export const ARG_SUFFIX = '__arg';

/** Resolve the body-side parameter list of a method. */
export function resolveCjMethodSpec(m: IRMethod): CjMethodSpec {
    const isAsync = m.isAsync || m.returnType.kind === 'promise';
    const params: CjParam[] = m.params.map((p) => {
        let type = p.type;
        // An omitted optional parameter is `undefined` on the TS side.
        if (p.isOptional && p.defaultValue === undefined) {
            if (!isNullableType(type) && !isAnyLike(type)) {
                type = { kind: 'nullable', inner: type };
            }
        }
        return { name: p.name, type, cjType: cjType(type) };
    });
    return {
        name: m.name,
        isAsync,
        isStatic: m.isStatic,
        params,
        returnType: isAsync && m.returnType.kind === 'promise' ? m.returnType.inner : m.returnType,
        cjReturnType: cjType(isAsync && m.returnType.kind === 'promise' ? m.returnType.inner : m.returnType),
        reassigned: new Set(),
        reassignedLocals: new Set(),
    };
}

export class CangjiePrintContext {
    readonly mod: IRModule;
    readonly unit: string;
    readonly className: string;
    /** Printed superclass when overridden (an API class extends the base `Exchange`). */
    readonly superClassName: string | undefined;
    /** REST parent module when printing a pro module (inherited method signatures). */
    readonly parentMod: IRModule | undefined;
    readonly paramDefaults: CjParamDefaults;
    /** Hand-written base overloads keyed by bare method name (empty in unit tests). */
    readonly baseSigs: CjBaseSigs;
    /** std packages the module needs (`'std.collection'`, `'std.math'`, ...). */
    readonly neededImports = new Set<string>();
    /** Call-site type of class methods whose override return was aligned to the base signature. */
    readonly alignedReturns = new Map<string, string>();
    /** Parameter Cangjie types of class methods whose override params were aligned to the base signature. */
    readonly alignedParams = new Map<string, ReadonlyArray<string>>();
    current: CjMethodSpec | null = null;

    private scopes: Array<Map<string, CjVarBinding>> = [];
    private usedNames = new Set<string>();
    private tempCounter = 0;
    private preludeStack: string[][] = [];
    /** Statement to run before `continue` while inside a lowered C-style `for` loop. */
    private continueFixups: Array<string | null> = [];
    private varWrites = new Map<string, IRType[]>();
    private varDecls = new Map<string, IRType>();
    /** Names bound to a printed type that deliberately overrides the TS/IR type
     * (arbitrary-precision `bigint` values stored as decimal String). */
    private forcedCjTypes = new Map<string, string>();
    /** Declared fields visible on `this`: the base contract table, overridden by the printed class. */
    private declaredProps: Map<string, IRType>;

    constructor(mod: IRModule, unit = '    ', className?: string, paramDefaults: CjParamDefaults = new Map(), superClassName?: string, baseSigs: CjBaseSigs = new Map(), parentMod?: IRModule) {
        this.mod = mod;
        this.unit = unit;
        this.className = capitalizeCj(className ?? mod.metadata.className ?? mod.classes[0]?.name ?? 'Exchange');
        this.superClassName = superClassName === undefined ? undefined : capitalizeCj(superClassName);
        this.paramDefaults = paramDefaults;
        this.baseSigs = baseSigs;
        this.parentMod = parentMod;
        this.declaredProps = new Map(Object.entries(CANGJIE_BASE_PROPERTIES));
        for (const p of mod.classes[0]?.properties ?? []) this.declaredProps.set(p.name, p.type);
    }

    /** True when the printed module or its inherited REST parent declares `method`. */
    hasOwnOrParentMethod(method: string): boolean {
        if (this.mod.classes.some((c) => c.methods.some((m) => m.name === method))) return true;
        return this.parentMod?.classes.some((c) => c.methods.some((m) => m.name === method)) ?? false;
    }

    /** The hand-written overload of `method` taking `argc` arguments, when the driver supplied one. */
    baseSigOf(method: string, argc: number): CjBaseSig | undefined {
        const overloads = this.baseSigs.get(method);
        if (overloads === undefined) return undefined;
        return overloads.find((o) => o.paramCjs.length === argc) ?? overloads.find((o) => o.paramCjs.length >= argc);
    }

    /** Aligned parameter Cangjie type of an overridden base method, if any. */
    alignedMethodParamCj(method: string, i: number): string | undefined {
        const params = this.alignedParams.get(method);
        return params === undefined ? undefined : params[i];
    }

    /**
     * Slot type of a method the printed module declares itself — the printed declaration, not the
     * call-site signature (the two can disagree on nullability when the checker widens a call
     * argument past the declared parameter).
     */
    ownMethodParamCj(method: string, i: number): string | undefined {
        for (const c of this.mod.classes) {
            const m = c.methods.find((x) => x.name === method);
            if (m === undefined) continue;
            const p = m.params[i];
            if (p === undefined) return undefined;
            const cj = cjType(p.type);
            // Same rule as the printed signature: only a default-less optional parameter is nullable.
            return p.isOptional && p.defaultValue === undefined && !isOptionCj(cj) ? `?${cj}` : cj;
        }
        if (this.parentMod !== undefined) {
            for (const c of this.parentMod.classes) {
                const m = c.methods.find((x) => x.name === method);
                if (m === undefined) continue;
                const p = m.params[i];
                if (p === undefined) return undefined;
                const ownParamCjs = m.params.map((x) => {
                    const paramCj = cjType(x.type);
                    return x.isOptional && x.defaultValue === undefined && !isOptionCj(paramCj) ? `?${paramCj}` : paramCj;
                });
                // Mirror alignOverrideParams from the REST print: an override whose printed
                // parameter was aligned to a hand-written base slot prints with the base type
                // (e.g. htx parseOHLCV(ohlcv: NullableDict) prints `Any` to match base Exchange).
                const aligned = this.alignInheritedParamCjs(method, ownParamCjs);
                return aligned[i];
            }
        }
        return undefined;
    }

    /** alignOverrideParams equivalent for inherited REST methods in a pro module. */
    private alignInheritedParamCjs(method: string, ownCjs: string[]): string[] {
        const overloads = this.baseSigs.get(method);
        if (overloads === undefined) return ownCjs;
        for (const o of overloads) {
            if (o.paramCjs.length !== ownCjs.length) continue;
            let compatible = true;
            let anyLoose = false;
            for (let i = 0; i < ownCjs.length; i++) {
                const base = o.paramCjs[i];
                const own = ownCjs[i];
                if (base === own) continue;
                if (base === 'Any') { anyLoose = true; continue; }
                if (own === 'Any' && base === 'Dict') { anyLoose = true; continue; }
                compatible = false;
                break;
            }
            if (!compatible || !anyLoose) continue;
            return ownCjs.map((own, i) => {
                if (o.paramCjs[i] === 'Any' && own !== 'Any') return 'Any';
                if (own === 'Any' && o.paramCjs[i] === 'Dict') return 'Dict';
                return own;
            });
        }
        return ownCjs;
    }

    /**
     * The hand-written overload cjc itself would resolve for these argument types — the printed
     * call must agree with the declaration, not the IR call site. Scoring per position: an exact
     * parameter type or an implicit boxing scores highest, a nullable slot prefers an omitted
     * argument, `Any` accepts anything; the overload with more bare (non-Option) parameters wins
     * ties, mirroring "a literal matches the bare overload, `None` the nullable one".
     */
    pickBaseSig(method: string, argCjs: ReadonlyArray<string | undefined>): CjBaseSig | undefined {
        const overloads = this.baseSigs.get(method);
        if (overloads === undefined || overloads.length === 0) return undefined;
        let best: CjBaseSig | undefined;
        let bestScore = -1;
        let bestBare = -1;
        for (const o of overloads) {
            if (o.paramCjs.length !== argCjs.length) continue;
            let score = 0;
            let bare = 0;
            let viable = true;
            for (let i = 0; i < argCjs.length; i++) {
                const pc = o.paramCjs[i];
                const ac = argCjs[i];
                if (ac === undefined) {
                    // An omitted argument materialises as a *bare* literal default — cjc picks the
                    // bare-parameter overload for it; only a valueless omission (`None`) needs
                    // the nullable slot.
                    score += pc.startsWith('?') ? 1 : 2;
                    continue;
                }
                if (ac === 'Nothing') {
                    score += pc.startsWith('?') ? 2 : 1;
                    continue;
                }
                if (pc === ac) { score += 2; bare++; continue; }
                if (pc === `?${ac}`) { score += 2; continue; }
                // The runtime aliases `OrderBook`/`WsOrderBook` to the `Dict` subclass.
                if ((pc === 'Dict' || pc === '?Dict') && (ac === 'OrderBook' || ac === '?OrderBook' || ac === 'WsOrderBook' || ac === '?WsOrderBook')) {
                    score += 2;
                    if (!ac.startsWith('?') && !pc.startsWith('?')) ++bare;
                    continue;
                }
                // A nullable argument *could* coerce to the bare slot (getOrThrow), but the
                // nullable overload is the faithful match: prefer it when both exist.
                if (ac.startsWith('?') && pc === ac.slice(1)) { score += 1; bare++; continue; }
                if (ac === 'Any') { score += 1; continue; }
                if (pc === 'Any') { score += 1; continue; }
                // A dynamically-typed list on either side satisfies any list parameter/argument
                // (element-wise coercion happens at the call site anyway). A specific element
                // type still wins over `Any`, so leave this score at zero.
                if (ac === 'ArrayList<Any>' && (pc.startsWith('ArrayList<') || pc.startsWith('?ArrayList<'))) { continue; }
                if ((pc === 'ArrayList<Any>' || pc === '?ArrayList<Any>') && (ac === 'ArrayList<Any>' || ac.startsWith('ArrayList<') || ac.startsWith('?ArrayList<'))) { score += 1; continue; }
                // A list whose element type only differs by Option-boxing is satisfiable via
                // element-wise coercion at the call site.
                if (listElemNullableCompat(pc, ac)) { score += 1; continue; }
                if (pc.startsWith('?')) { score += 1; continue; }
                if ((pc === 'Float64' && ac === 'Int64') || (pc === 'Int64' && ac === 'Float64')) { score += 1; continue; }
                viable = false;
                break;
            }
            if (!viable) continue;
            if (score > bestScore || (score === bestScore && bare > bestBare)) {
                best = o;
                bestScore = score;
                bestBare = bare;
            }
        }
        return best;
    }

    /** Declared IR type of a field read through `this.<name>`, if known (base contract or own class). */
    declaredPropType(name: string): IRType | undefined {
        return this.declaredProps.get(name);
    }

    ind(level: number): string {
        return indentOf(level, this.unit);
    }

    useImport(pkg: string): void {
        this.neededImports.add(pkg);
    }

    /**
     * Declared parameters (defaults included) of a callee: the external table by owner first, then
     * the class actually rendered (`classes[0]`) and the module-level functions, then the table by
     * bare method name (base methods reached through `this`). A table entry named after the
     * printed class is skipped: an exchange and its abstract API class may share one name, and a
     * callee declared in the printed class must use the module's own default.
     */
    resolveCalleeParams(declaringClass: string | undefined, method: string, arity?: number): readonly IRParam[] | undefined {
        const printed = this.mod.classes[0];
        const m = printed?.methods.find((x) => x.name === method);
        // The module's own declaration wins; otherwise an inherited method (e.g. a pro module
        // calling the REST class of the same name) uses the exact `<Class>.<method>` entry first.
        if (m !== undefined) return m.params;
        if (declaringClass !== undefined) {
            const exact = this.paramDefaults.get(`${declaringClass}.${method}`);
            if (exact !== undefined) {
                // A same-named entry only wins when it actually describes this call's arity (an
                // unrelated class with the same name in the table must not shadow the bare key).
                const foreign = declaringClass !== printed?.name;
                if (foreign || (arity !== undefined && exact.length >= arity)) return exact;
            }
        }
        const f = this.mod.functions.find((x) => x.name === method);
        if (f !== undefined) return f.params;
        return this.paramDefaults.get(method);
    }

    // -----------------------------------------------------------------------
    // Method lifecycle
    // -----------------------------------------------------------------------

    /** Start printing a method body: run the whole-body analyses once. */
    beginMethod(spec: CjMethodSpec, body: readonly IRStmt[]): void {
        this.current = spec;
        this.scopes = [new Map()];
        this.usedNames = new Set(spec.params.map((p) => p.name));
        this.tempCounter = 0;
        this.preludeStack = [];
        this.continueFixups = [];
        this.varWrites = new Map();
        this.varDecls = new Map();
        this.forcedCjTypes = new Map();
        const paramNames = new Set(spec.params.map((p) => p.name));
        walkIR(body, (node) => {
            switch (node.kind) {
            case 'varDecl':
                this.varDecls.set(node.name, node.varType);
                return;
            case 'assign': {
                const name = targetVarName(node.target);
                if (name === undefined) return;
                if (paramNames.has(name)) spec.reassigned.add(name);
                else spec.reassignedLocals.add(name);
                this.recordWrite(name, node.value.type);
                return;
            }
            case 'compoundAssign': {
                const name = targetVarName(node.target);
                if (name === undefined) return;
                if (paramNames.has(name)) spec.reassigned.add(name);
                else spec.reassignedLocals.add(name);
                this.recordWrite(name, compoundResultType(node.op, node.value.type));
                return;
            }
            default:
                return;
            }
        });
        // Bind the parameters as the body sees them. A reassigned parameter is immutable in
        // Cangjie, so it arrives as `name__arg`; the core rebinds it with `var name = name__arg`
        // (that declaration is what binds the original name inside the core).
        for (const p of spec.params) {
            const irName = spec.reassigned.has(p.name) ? `${p.name}${ARG_SUFFIX}` : p.name;
            this.declareVar(irName, p.type, p.cjType);
        }
    }

    endMethod(): void {
        this.current = null;
    }

    private recordWrite(name: string, type: IRType): void {
        let writes = this.varWrites.get(name);
        if (!writes) this.varWrites.set(name, writes = []);
        writes.push(type);
    }

    /**
     * Declared type of a local, widened to float when a lower-typed `int` local also receives
     * float writes (TS `number` is one runtime type; Cangjie would otherwise reject the store).
     */
    resolveVarType(name: string, declared: IRType): IRType {
        if (declared.kind !== 'int') return declared;
        const writes = this.varWrites.get(name);
        if (!writes) return declared;
        for (const w of writes) {
            if (unwrapNullable(w).kind === 'float') return IR_FLOAT;
        }
        return declared;
    }

    /** Type a local was declared with in the current method (after widening), if known. */
    declaredTypeOf(name: string): IRType | undefined {
        return this.varDecls.get(name);
    }

    isReassignedLocal(name: string): boolean {
        return this.current?.reassignedLocals.has(name) ?? false;
    }

    // -----------------------------------------------------------------------
    // Scopes
    // -----------------------------------------------------------------------

    pushScope(): void {
        this.scopes.push(new Map());
    }

    popScope(): void {
        this.scopes.pop();
    }

    /** Bind a variable in the innermost scope and return its Cangjie spelling. */
    declareVar(irName: string, declType: IRType, cjOverride?: string): CjVarBinding {
        const binding: CjVarBinding = { cjName: cjIdent(irName), declType, declCj: cjOverride ?? cjType(declType) };
        this.scopes[this.scopes.length - 1].set(irName, binding);
        this.usedNames.add(irName);
        this.varDecls.set(irName, declType);
        return binding;
    }

    /**
     * Bind a variable whose Cangjie type is known as a printed type string (a tuple slot read
     * from the actual printed callee's return type — the IR type may disagree with the
     * hand-written overload cjc actually resolves).
     */
    declareVarCj(irName: string, declCj: string): CjVarBinding {
        const binding: CjVarBinding = { cjName: cjIdent(irName), declType: { kind: 'any' }, declCj };
        this.scopes[this.scopes.length - 1].set(irName, binding);
        this.usedNames.add(irName);
        return binding;
    }

    /** Mark a local whose declared Cangjie type overrides the TS/IR type. */
    markForcedCjType(irName: string, cj: string): void {
        this.forcedCjTypes.set(irName, cj);
    }

    forcedCjTypeOf(irName: string): string | undefined {
        return this.forcedCjTypes.get(irName);
    }

    lookupVar(irName: string): CjVarBinding | undefined {
        for (let i = this.scopes.length - 1; i >= 0; i--) {
            const found = this.scopes[i].get(irName);
            if (found) return found;
        }
        return undefined;
    }

    /** A user name whose Cangjie spelling must not be captured by a printer temp. */
    reserveName(irName: string): void {
        this.usedNames.add(irName);
    }

    freshTemp(prefix = '__t'): string {
        let name = '';
        do {
            name = `${prefix}${this.tempCounter++}`;
        } while (this.usedNames.has(name));
        this.usedNames.add(name);
        return name;
    }

    // -----------------------------------------------------------------------
    // Statement preludes (statements lifted out of an expression)
    // -----------------------------------------------------------------------

    pushPreludeFrame(): void {
        this.preludeStack.push([]);
    }

    popPreludeFrame(): string[] {
        return this.preludeStack.pop() ?? [];
    }

    /** Prepend `line` (unindented) to the statement currently being printed. */
    emitPrelude(line: string): void {
        const frame = this.preludeStack[this.preludeStack.length - 1];
        if (frame === undefined) {
            throw new Error(`CangjiePrinter: cannot lift a statement out of an expression in ${this.current?.name ?? '<module>'}`);
        }
        frame.push(line);
    }

    get canLiftStatements(): boolean {
        return this.preludeStack.length > 0;
    }

    // -----------------------------------------------------------------------
    // Loops
    // -----------------------------------------------------------------------

    /** Register the update statement of a lowered C-style `for`; null for loops without one. */
    pushContinueFixup(update: string | null): void {
        this.continueFixups.push(update);
    }

    popContinueFixup(): void {
        this.continueFixups.pop();
    }

    currentContinueFixup(): string | null {
        return this.continueFixups[this.continueFixups.length - 1] ?? null;
    }
}

function targetVarName(target: IRExpr): string | undefined {
    return target.kind === 'varRef' ? target.name : undefined;
}

/** Static type a compound assignment stores into its target. */
function compoundResultType(op: 'numAdd' | 'strConcat' | 'sub' | 'mul' | 'div' | 'mod', valueType: IRType): IRType {
    if (op === 'strConcat') return { kind: 'string' };
    if (op === 'div') return IR_FLOAT;
    if (op === 'numAdd' || op === 'sub' || op === 'mul' || op === 'mod') {
        return unwrapNullable(valueType).kind === 'float' ? IR_FLOAT : valueType;
    }
    return valueType;
}
