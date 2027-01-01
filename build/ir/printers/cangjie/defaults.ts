// Parameter declarations of the callees the printer has to fill arguments for, but that are not
// methods of the printed class.
//
// Cangjie `open` functions cannot declare defaults, so the printer materialises every omitted
// optional argument at the call site. Declarations come from three places:
//   1. the printed module itself — no table needed;
//   2. modules the driver lowers anyway (base `Exchange`, `base/functions/*`, the abstract API
//      class, parent exchanges) — registered with `addModuleParamDefaults`;
//   3. hand-written base members above the transpile marker, which no IR pass ever reaches —
//      `collectHandwrittenParamDefaults` reads their signatures straight from the TS AST.
//
// Keys: `<Class>.<method>` for an exact owner, bare `<method>` for any owner. First writer wins.

import ts from 'typescript6';
import type { IRExpr, IRParam } from '../../types.js';

/** The printer's `paramDefaults`: parameter declarations keyed as described above. */
export type CjParamTable = Map<string, IRParam[]>;

/** Register every method of one class under its exact key and the bare method name. */
export function addClassParamDefaults(table: CjParamTable, cls: { name: string; methods: ReadonlyArray<{ name: string; params: IRParam[] }> }): void {
    for (const m of cls.methods) {
        const exact = `${cls.name}.${m.name}`;
        if (!table.has(exact)) table.set(exact, m.params);
        if (!table.has(m.name)) table.set(m.name, m.params);
    }
}

/** Register a lowered module: its classes (`addClassParamDefaults`) and its top-level functions (bare name). */
export function addModuleParamDefaults(table: CjParamTable, mod: {
    classes: ReadonlyArray<{ name: string; methods: ReadonlyArray<{ name: string; params: IRParam[] }> }>;
    functions: ReadonlyArray<{ name: string; params: IRParam[] }>;
}): void {
    for (const cls of mod.classes) addClassParamDefaults(table, cls);
    for (const f of mod.functions) {
        if (!table.has(f.name)) table.set(f.name, f.params);
    }
}

/**
 * A default the caller can reproduce, as IR: `undefined`, `null`, a boolean, a number, a string,
 * `{}`, `[]`, a named constant (`DECIMAL_PLACES`), or a conditional over those
 * (`descending ? -1 : 1`, see `sortBy`). Anything else (a member access, a call, a non-empty
 * collection) returns undefined: the printer would then refuse the call rather than invent a value.
 */
export function defaultValueOf(node: ts.Expression): IRExpr | undefined {
    const kind = node.kind;
    const isUndefined = (kind === ts.SyntaxKind.Identifier && node.getText() === 'undefined');
    if (kind === ts.SyntaxKind.NullKeyword || isUndefined) return { kind: 'nullLit', type: { kind: 'null' } };
    if (kind === ts.SyntaxKind.TrueKeyword || kind === ts.SyntaxKind.FalseKeyword) {
        return { kind: 'boolLit', value: kind === ts.SyntaxKind.TrueKeyword, type: { kind: 'bool' } };
    }
    if (kind === ts.SyntaxKind.NumericLiteral) {
        const raw = node.getText();
        const value = Number(raw);
        const radix = /0[xXoObB]/.test(raw);
        return /[.eE]/.test(raw) && !radix
            ? { kind: 'floatLit', value, raw, type: { kind: 'float' } }
            : { kind: 'intLit', value, raw, type: { kind: 'int' } };
    }
    if (kind === ts.SyntaxKind.PrefixUnaryExpression) {
        const unary = node as ts.PrefixUnaryExpression;
        const inner = unary.operator === ts.SyntaxKind.MinusToken ? defaultValueOf(unary.operand) : undefined;
        if (inner?.kind === 'intLit' || inner?.kind === 'floatLit') return { ...inner, value: -inner.value, raw: `-${inner.raw ?? inner.value}` };
        return undefined;
    }
    if (kind === ts.SyntaxKind.StringLiteral || kind === ts.SyntaxKind.NoSubstitutionTemplateLiteral) {
        return { kind: 'strLit', value: (node as ts.StringLiteralLike).text, type: { kind: 'string' } };
    }
    // A named constant or an earlier parameter: the printer resolves the latter at the call site.
    if (kind === ts.SyntaxKind.Identifier) return { kind: 'varRef', name: node.getText(), type: { kind: 'any' } };
    if (kind === ts.SyntaxKind.PropertyAccessExpression && node.getText() === 'Number.MAX_SAFE_INTEGER') {
        return { kind: 'intLit', value: 9007199254740991, raw: '9007199254740991', type: { kind: 'int' } };
    }
    const cond = node as ts.ConditionalExpression;
    if (kind === ts.SyntaxKind.ConditionalExpression) {
        const condition = defaultValueOf(cond.condition);
        const thenExpr = defaultValueOf(cond.whenTrue);
        const elseExpr = defaultValueOf(cond.whenFalse);
        if (condition === undefined || thenExpr === undefined || elseExpr === undefined) return undefined;
        return { kind: 'ternary', cond: condition, thenExpr, elseExpr, type: thenExpr.type };
    }
    const object = node as ts.ObjectLiteralExpression;
    if (kind === ts.SyntaxKind.ObjectLiteralExpression && object.properties.length === 0) {
        return { kind: 'dictLit', entries: [], type: { kind: 'dict', value: { kind: 'any' } } };
    }
    const array = node as ts.ArrayLiteralExpression;
    if (kind === ts.SyntaxKind.ArrayLiteralExpression && array.elements.length === 0) {
        return { kind: 'arrayLit', elements: [], type: { kind: 'array', elem: { kind: 'any' } } };
    }
    return undefined;
}

/**
 * Parameters of a hand-written signature: names, `isOptional`, and a `defaultValue` for every
 * plain-literal default. Undefined when a default is anything the caller could not reproduce.
 */
function handwrittenParams(parameters: ts.NodeArray<ts.ParameterDeclaration>): IRParam[] | undefined {
    const params: IRParam[] = [];
    for (const p of parameters) {
        if (!ts.isIdentifier(p.name)) return undefined;
        const init = p.initializer;
        const defaultValue = init === undefined ? undefined : defaultValueOf(init);
        if (init !== undefined && defaultValue === undefined) return undefined;
        params.push({
            name: p.name.text,
            type: { kind: 'any' },
            ...(defaultValue ? { defaultValue } : {}),
            isRest: p.dotDotDotToken !== undefined,
            isOptional: p.questionToken !== undefined || init !== undefined,
        });
    }
    return params;
}

/**
 * The functions behind top-level declarations: every `function f (...)`, plus each arrow-function
 * or function-expression constant — all of a comma-separated `const a = ..., b = ...` list.
 */
function topLevelFunctionsOf(stmt: ts.Statement): Array<{ name: string; parameters: ts.NodeArray<ts.ParameterDeclaration> }> {
    if (ts.isFunctionDeclaration(stmt) && stmt.name !== undefined && stmt.parameters !== undefined) {
        return [{ name: stmt.name.text, parameters: stmt.parameters }];
    }
    const out: Array<{ name: string; parameters: ts.NodeArray<ts.ParameterDeclaration> }> = [];
    if (ts.isVariableStatement(stmt)) {
        for (const decl of stmt.declarationList.declarations) {
            const init = decl.initializer;
            const fn = init !== undefined && (ts.isArrowFunction(init) || ts.isFunctionExpression(init)) ? init : undefined;
            if (fn !== undefined && ts.isIdentifier(decl.name)) out.push({ name: decl.name.text, parameters: fn.parameters });
        }
    }
    return out;
}

/**
 * Hand-written declarations of `sourceFile` that start before `beforePos` (the transpile marker):
 * methods of `className` — of every class when `className` is omitted — and top-level functions.
 * The IR skips them, so their signatures are read from the syntax tree. Anything with a default
 * the caller could not reproduce is left out on purpose. Types are not resolved here — the
 * printer takes the argument type from the callee's signature and only needs the default itself.
 */
export function collectHandwrittenParamDefaults(sourceFile: ts.SourceFile, className: string | undefined, beforePos: number): CjParamTable {
    const table: CjParamTable = new Map();
    const register = (name: string, parameters: ts.NodeArray<ts.ParameterDeclaration>, owner: string | undefined): void => {
        const params = handwrittenParams(parameters);
        if (params !== undefined) {
            if (owner === undefined) {
                const existing = table.get(name);
                if (existing === undefined) {
                    table.set(name, params);
                } else if (!existing.some((p) => p.defaultValue !== undefined) && params.some((p) => p.defaultValue !== undefined)) {
                    // Overloaded free functions (hmac/hash/...): the first declaration may be a
                    // required-signature overload; prefer the one that carries the real default.
                    table.set(name, params);
                }
            } else {
                addClassParamDefaults(table, { name: owner, methods: [{ name, params }] });
            }
        }
    };
    ts.forEachChild(sourceFile, (child) => {
        const node = child as ts.Statement;
        if (node.getStart(sourceFile) >= beforePos) return;
        if (ts.isClassDeclaration(node) && node.name !== undefined && (className === undefined || node.name.text === className)) {
            for (const member of node.members) {
                if (member.getStart(sourceFile) >= beforePos || !ts.isMethodDeclaration(member)) continue;
                register(member.name.getText(sourceFile), member.parameters, node.name!.text);
            }
            return;
        }
        for (const fn of topLevelFunctionsOf(node)) register(fn.name, fn.parameters, undefined);
    });
    return table;
}
