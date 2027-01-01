// Cangjie base-test transpiler: lowers the official TS base tests
// (`ts/src/test/base/test.*.ts` as enabled by `tests.init.ts`) into Cangjie modules under
// `cangjie/target/base_tests/gen/` plus a runner `main()` that executes each entry function.
//
// Usage: tsx build/cangjieBaseTests.ts
//
// The printer/IR setup mirrors `build/cangjieTranspiler.ts` (paramDefaults + hand-written base
// signatures). Tests that cannot be auto-transpiled (cryptography needs noble, language-specific
// tests use Node APIs) are covered by hand-written functions in `cangjie/tests/base_test_manual.cj`.

import fs from 'node:fs';
import path from 'node:path';
import { createIRProgram } from './ir/program.js';
import { lowerSourceFile } from './ir/lower.js';
import { CangjiePrinter } from './ir/printers/cangjie.js';
import { addModuleParamDefaults, collectHandwrittenParamDefaults } from './ir/printers/cangjie/defaults.js';
import type { CjBaseSig } from './ir/printers/cangjie/context.js';
import type { IRParam } from './ir/types.js';

const ROOT = process.cwd();
const TS_SRC = path.join(ROOT, 'ts/src');
const BASE_SRC = path.join(TS_SRC, 'base');
const TEST_DIR = path.join(TS_SRC, 'test/base');
const SHARED_METHODS = path.join(TS_SRC, 'test/Exchange/base/test.sharedMethods.ts');
const OUT_DIR = path.join(ROOT, 'cangjie/target/base_tests');
const GEN_DIR = path.join(OUT_DIR, 'gen');
const BASE_MARKER = '// METHODS BELOW THIS LINE ARE TRANSPILED FROM TYPESCRIPT';

/** Hand-written Cangjie equivalents of tests the TS transpiler cannot lower. */
const MANUAL_TESTS: Array<{ name: string }> = [{ name: 'testCryptography' }, { name: 'testLanguageSpecific' }];

function walkTs(dir: string): string[] {
    return fs.readdirSync(dir, { withFileTypes: true }).flatMap((entry) => {
        const full = path.join(dir, entry.name);
        return entry.isDirectory() ? walkTs(full) : entry.name.endsWith('.ts') ? [full] : [];
    });
}

function scrapeBaseSigs(): Map<string, CjBaseSig[]> {
    const table = new Map<string, CjBaseSig[]>();
    const sig = /^[ \t]*(?:public |private )?(?:open |static )*(?:open |static )*func\s+`?([A-Za-z_][A-Za-z0-9_]*)`?\s*\(([^)]*)\)\s*:\s*([^{]+?)\s*\{/gm;
    const files = ['exchange_base.cj', 'precise.cj', 'runtime.cj', ...fs.readdirSync(path.join(ROOT, 'cangjie/src')).filter((f) => f.startsWith('ws_') && f.endsWith('.cj')).sort()];
    for (const file of files) {
        const source = fs.readFileSync(path.join(ROOT, 'cangjie/src', file), 'utf8');
        for (const match of source.matchAll(sig)) {
            const [, name, rawParams, ret] = match;
            const paramCjs = rawParams === '' ? [] : rawParams.split(',').map((p) => p.slice(p.indexOf(':') + 1).trim());
            if (paramCjs.some((c) => c === '')) continue;
            const list = table.get(name) ?? [];
            list.push({ paramCjs, retCj: ret });
            table.set(name, list);
        }
    }
    return table;
}

/** Enabled test files and entry functions from `tests.init.ts` (comments ignored). */
function enabledTests(): Array<{ file: string; stem: string; entry: string }> {
    const initSource = fs.readFileSync(path.join(TEST_DIR, 'tests.init.ts'), 'utf8');
    const imports = new Map<string, string>();
    for (const match of initSource.matchAll(/^import (\w+) from '\.\/([^']+)\.js';/gm)) {
        imports.set(match[1], match[2]);
    }
    const called: string[] = [];
    for (const match of initSource.matchAll(/^\s{4}(?:await )?(\w+)\s*\(\);/gm)) {
        called.push(match[1]);
    }
    const result: Array<{ file: string; stem: string; entry: string }> = [];
    const seen = new Set<string>();
    for (const fn of called) {
        const rel = imports.get(fn);
        if (rel === undefined || seen.has(rel)) continue;
        seen.add(rel);
        // Node-only / language-specific suites are not transpilable; skip in the automatic lane.
        if (rel === 'test.cryptography' || rel === 'language_specific/test.languageSpecific') continue;
        const file = path.join(TEST_DIR, `${rel}.ts`);
        result.push({ file, stem: rel.replace(/\//g, '_'), entry: fn });
    }
    return result;
}

function buildParamDefaults(ctx: ReturnType<typeof createIRProgram>): Map<string, IRParam[]> {
    const table = new Map<string, IRParam[]>();
    const baseSf = ctx.program.getSourceFile(path.join(BASE_SRC, 'Exchange.ts'));
    if (baseSf === undefined) throw new Error('cangjieBaseTests: ts/src/base/Exchange.ts missing from program');
    const marker = baseSf.text.indexOf(BASE_MARKER);
    addModuleParamDefaults(table, lowerSourceFile(baseSf, ctx.checker, { strict: false, minStartPos: marker + BASE_MARKER.length }));
    for (const [key, params] of collectHandwrittenParamDefaults(baseSf, 'BaseExchange', marker)) {
        if (!table.has(key)) table.set(key, params);
    }
    for (const abs of walkTs(BASE_SRC).sort()) {
        if (abs === path.join(BASE_SRC, 'Exchange.ts')) continue;
        const sf = ctx.program.getSourceFile(abs);
        if (sf === undefined) continue;
        for (const [key, params] of collectHandwrittenParamDefaults(sf, undefined, Number.MAX_SAFE_INTEGER)) {
            if (!table.has(key)) table.set(key, params);
        }
    }
    // Shared-method helper signatures (lowering the whole module trips its Node-only branches).
    const sharedExchangeProp: IRParam[] = [
        { name: 'exchange', type: { kind: 'any' }, isRest: false, isOptional: false },
        { name: 'key', type: { kind: 'string' }, isRest: false, isOptional: false },
        { name: 'defaultValue', type: { kind: 'any' }, defaultValue: { kind: 'nullLit', type: { kind: 'null' } }, isRest: false, isOptional: true },
    ];
    if (!table.has('exchangeProp')) table.set('exchangeProp', sharedExchangeProp);
    const sharedAssertDeepEqual: IRParam[] = [
        { name: 'exchange', type: { kind: 'any' }, isRest: false, isOptional: false },
        { name: 'skippedProperties', type: { kind: 'any' }, isRest: false, isOptional: false },
        { name: 'method', type: { kind: 'string' }, isRest: false, isOptional: false },
        { name: 'a', type: { kind: 'any' }, isRest: false, isOptional: false },
        { name: 'b', type: { kind: 'any' }, isRest: false, isOptional: false },
    ];
    if (!table.has('assertDeepEqual')) table.set('assertDeepEqual', sharedAssertDeepEqual);
    return table;
}

function main(): void {
    const tests = enabledTests();
    fs.rmSync(OUT_DIR, { recursive: true, force: true });
    fs.mkdirSync(GEN_DIR, { recursive: true });

    const files = [
        ...tests.map((t) => path.relative(ROOT, t.file)),
        './ts/src/base/Exchange.ts',
        './ts/src/base/Precise.ts',
        './ts/src/test/Exchange/base/test.sharedMethods.ts',
        ...walkTs(BASE_SRC).map((abs) => path.relative(ROOT, abs)),
    ];
    const ctx = createIRProgram([...new Set(files)], ROOT);
    const paramDefaults = buildParamDefaults(ctx);
    const printer = new CangjiePrinter(paramDefaults, scrapeBaseSigs());

    const entries: Array<{ name: string; isAsync: boolean; source: string }> = [];
    for (const test of tests) {
        const sf = ctx.program.getSourceFile(test.file);
        if (sf === undefined) throw new Error(`cangjieBaseTests: ${test.file} missing from program`);
        const mod = lowerSourceFile(sf, ctx.checker, { strict: true });
        const code = printer.printModule(mod);
        fs.writeFileSync(path.join(GEN_DIR, `${test.stem}.cj`), code);
        const defFn = mod.functions.find((f) => f.name === test.entry);
        if (defFn === undefined) throw new Error(`cangjieBaseTests: entry function ${test.entry} not lowered from ${test.file}`);
        entries.push({ name: test.entry, isAsync: defFn.isAsync, source: path.basename(test.file) });
    }
    for (const manual of MANUAL_TESTS) {
        entries.push({ name: manual.name, isAsync: false, source: 'cangjie/tests/base_test_manual.cj' });
    }

    const runner: string[] = ['package ccxt', '', 'main(): Int64 {', '    var passed: Int64 = 0', '    var failed: Int64 = 0'];
    for (const entry of entries) {
        runner.push('    try {');
        runner.push(`        ${entry.name}()${entry.isAsync ? '.get()' : ''}`);
        runner.push(`        println("PASS ${entry.name}")`);
        runner.push('        passed += 1');
        runner.push('    } catch (e: Exception) {');
        runner.push(`        println("FAIL ${entry.name}: " + e.message)`);
        runner.push('        failed += 1');
        runner.push('    }');
    }
    runner.push('    println("base tests: " + passed.toString() + " passed, " + failed.toString() + " failed")');
    runner.push('    if (failed == 0) { return 0 }');
    runner.push('    1');
    runner.push('}');
    fs.writeFileSync(path.join(OUT_DIR, 'runner.cj'), runner.join('\n') + '\n');
    fs.writeFileSync(path.join(OUT_DIR, 'manifest.json'), JSON.stringify(entries, null, 2));
    console.log(`cangjie base tests: ${tests.length} transpiled + ${MANUAL_TESTS.length} manual -> ${entries.length} entries -> ${path.relative(ROOT, GEN_DIR)}`);
}

main();