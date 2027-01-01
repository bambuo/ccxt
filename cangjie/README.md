# CCXT — Cangjie backend

Generated Cangjie (`package ccxt`) bindings for CCXT. Everything under `src/*.cj` is generated
from the TypeScript source (and ignored by git, see `.gitignore`) except the hand-written
runtime files listed in `scripts/runtime-files.txt` (`dict`, `errors`, `runtime`, `extensions`,
`precise`, `json`, `http`, `ws_*`, crypto helpers, `exchange_base`) plus `selftest.cj`, which is
compiled and run by `scripts/selftest.sh`.

## Layout

| Path | Content |
|---|---|
| `src/<exchange>.cj` | REST exchange class (`<Exchange> <: <Exchange>Api`) |
| `src/<exchange>_api.cj` | implicit API methods generated from `ts/src/abstract/<exchange>.ts` |
| `src/<exchange>_pro.cj` | WebSocket / Pro class (`<Exchange>Pro <: <Exchange>`; aliases extend `<Parent>Pro`) |
| `src/exchange_base.cj` | hand-written `Exchange` base: HTTP/signing, markets, pagination, WS client/watch helpers |
| `src/ws_*.cj` | hand-written WS runtime: `FutureInterface`, libcurl `WsConnection`, `Client`/`WsClient`, `SyncDict`, caches, `WsOrderBook` |
| `src/mexc_proto.cj` | hand-written MEXC PushDataV3ApiWrapper protobuf decoder for binary WS frames |
| `tests/test_runner.cj` | hand-written test runner: static request/response/WS frame fixtures, live public unified-method tests, `--idTests` |
| `tests/base_test_support.cj` | hand-written support for the transpiled official base tests (`assert`, `testSharedMethods.assertDeepEqual`/`exchangeProp`) |
| `tests/base_test_manual.cj` | hand-written equivalents of non-transpilable base tests (`testCryptography`: hash/hmac/ecdsa/jwt/crc32; portable parts of `testLanguageSpecific`) |
| `tests/base_ws_test_manual.cj` | Cangjie-native WS base tests: `ArrayCache`/`ArrayCacheBy*` semantics, `WsOrderBook`/`CountedOrderBook`/`IndexedOrderBook`, `WsClient` futures/resolve/reject/rejectAll/close/onPong/throttle/connect-headers/options, WS URL guard, `Exchange.close` cleanup |
| `scripts/runtime-files.txt` | canonical list of the 27 hand-written runtime sources compiled into every exchange (single source of truth; `selftest.cj` is separate) |
| `scripts/env.sh` | shared toolchain resolution (`CJC`, `CANGJIE_HOME`, version check, macOS `SDKROOT`, runtime library paths) |
| `scripts/selftest.sh` | compile + run the offline runtime selftest |
| `scripts/test-runner.sh` | generate dispatch + compile + run one exchange (request/response/WS fixtures, live unified, idTests); `--baseTests` runs the runtime selftest and the official REST base tests (`build/cangjieBaseTests.ts`); `--baseTests --ws` runs selftest + the native WS base suite (`tests/base_ws_test_manual.cj`) |
| `scripts/test-offline.sh` | static request/response/WS fixture tests for a curated default set or `all` (every exchange with a static fixture) |
| `scripts/build-exchange.sh` | compile one exchange's REST chain (+ Pro closure) to a static library |
| `scripts/build-all.sh` | compile every generated REST + Pro exchange in parallel |
| `target/` | gitignored build output (`target/ci`, `target/tests`, `target/base_tests`, `target/base_ws_tests`) |

## Transpiling

The transpiler reads `ts/src/abstract/<id>.ts`, so export exchanges and emit the implicit API
first (other backends do the same in their `pre-transpile-*` scripts):

```bash
npm run pre-transpile-cj          # export-exchanges + emitAPI

# REST (106 exchanges)
npm run transpileCJRest           # tsx build/cangjieTranspiler.ts --all
# (`npm run transpileCJ` is the older REST-only alias; `transpileCJSingle` targets given ids)

# Pro / WebSocket layers (78 exchanges -> <id>_pro.cj)
npm run transpileCJPro            # tsx build/cangjieTranspiler.ts --pro --all

# Scoped
npm run transpileCJSingle -- binance
npx tsx build/cangjieTranspiler.ts --pro binance okx coincheck
```

The `CangjiePrinter` lives in `build/ir/printers/cangjie*`; the driver scrapes hand-written
base overload signatures directly from `exchange_base.cj`, `precise.cj`, `runtime.cj` and the
`ws_*.cj` files (it does not read `scripts/runtime-files.txt` yet, so update both sides if a
new signature-bearing runtime file is added). Re-run the transpiler whenever a hand-written
base method changes.

## Building & testing

Requirements: Cangjie SDK 1.2.1 (`cjc-version` in `cjpm.toml`; `cjpm build` is configured for
`output-type = "static"`, `link-option = "-lcurl"`) and the libcurl development headers/library
(`-lcurl`). On Ubuntu: `sudo apt-get install -y libcurl4-openssl-dev pkg-config`.

`scripts/env.sh` resolves the compiler from the first candidate whose `--version` matches the
`cjc-version` in `cjpm.toml` (currently 1.2.1) among, in order: `cjc` on `PATH` ->
`$CANGJIE_HOME/bin/cjc` -> `$HOME/Library/Cangjie/<version>/bin/cjc` ->
`$HOME/.cangjie/<version>/bin/cjc`; an explicit `$CJC` always wins (even with a mismatched
version). It also aligns `CANGJIE_HOME` with the selected SDK so `cjc` cannot load another
version's stdlib, sets `SDKROOT` on macOS (needed to link system libraries such as libcurl), and
exports `DYLD_FALLBACK_LIBRARY_PATH` / `LD_LIBRARY_PATH` so compiled executables find
`libcangjie-runtime`. All scripts work from any directory, write only under their output dir, and
propagate non-zero exit codes:

```bash
# Offline selftest: runtime list + src/selftest.cj -> ${CJ_OUT:-${TMPDIR:-/tmp}/ccxt-cangjie}/selftest
bash cangjie/scripts/selftest.sh
npm run test-cangjie-selftest        # same via npm

# Static request + response fixture tests (official ts/src/test/static/<type>/<ex>.json):
# all 92 fixture exchanges pass (90 executed + apex/lighter platform-skipped for parity with
# the other non-WASM backends; 7,477 request+response fixture entries total).
bash cangjie/scripts/test-offline.sh both         # curated default set (26 exchanges)
CANGJIE_TEST_JOBS=4 bash cangjie/scripts/test-offline.sh both all  # full 92-exchange lane
npm run test-cangjie-offline         # same via npm
npm run request-cangjie -- bitstamp  # single mode/exchange
node run-tests --cangjie --request --response bitstamp coinbase kraken

# Static WS frame fixture tests (official ts/src/test/static/ws/<ex>.json): replay canned
# frames through the mocked WS transport, assert watch* results and sent subscription frames.
# All 52 exchange fixtures pass (399 entries across 36 methods); CI runs the full 52 set.
bash cangjie/scripts/test-offline.sh ws
npm run ws-tests-cangjie              # same via npm
bash cangjie/scripts/test-runner.sh bitstamp --wsTests  # single exchange

# Live public unified-method tests (no static fixture flags -> loadMarkets + fetchCurrencies/
# fetchTicker/fetchTickers/fetchOrderBook/fetchTrades/fetchOHLCV/fetchStatus/fetchTime):
bash cangjie/scripts/test-runner.sh bitstamp
node run-tests --cangjie bitstamp
node run-tests --cangjie kraken BTC/USDT

# Offline brokerId (--idTests) tests: all 30 official brokerId exchanges
# (binance okx cryptocom bybit kucoin kucoinfutures bitget mexc htx woo bingx phemex
#  blofin hyperliquid coinbaseinternational coinbase woofipro xt paradex hashkey
#  cryptomus derive modetrade backpack toobit weex foxbit bithumb extended bit2me)
bash cangjie/scripts/test-runner.sh --idTests
npm run id-tests-cangjie
node run-tests --cangjie bit2me --idTests
# Offline base tests: runtime selftest + the official ts/src/test/base suite (68 tests:
# 66 transpiled by build/cangjieBaseTests.ts per tests.init.ts + hand-written testCryptography
# and portable pieces of testLanguageSpecific; needs npx/tsx and node_modules to transpile):
bash cangjie/scripts/test-runner.sh --baseTests
npm run test-base-rest-cangjie
# Offline WS base tests: runtime selftest + Cangjie-native WS base suite (tests/base_ws_test_manual.cj):
bash cangjie/scripts/test-runner.sh --baseTests --ws
npm run test-base-ws-cangjie

# Per-exchange staticlib (REST inheritance chain, plus <id>_pro.a when src/<id>_pro.cj exists)
bash cangjie/scripts/build-exchange.sh coincheck
# -> cangjie/target/ci/libs/coincheck.a, coincheck_pro.a; logs in cangjie/target/ci/logs/

# Every REST + Pro exchange in parallel (default 4 jobs, override with [jobs] or JOBS=...)
bash cangjie/scripts/build-all.sh
bash cangjie/scripts/build-all.sh 4
# -> cangjie/target/ci/libs/*.a, logs/*.txt, summary.txt; non-zero if any build fails
```

Environment variables: `CJC` (compiler path), `CANGJIE_HOME`, `CJ_OUT` (override the output
directory for any script), `CJ_TEST_OUT` (dispatch/binaries for `test-runner.sh`, default
`cangjie/target/tests`), `JOBS` (default parallelism of `build-all.sh`),
`CANGJIE_OFFLINE_EXCHANGES` (curated default set `bitstamp coinbase kraken bitvavo bithumb bitso okx extended delta hollaex gate bybit bitget polymarket grvt hyperliquid whitebit paradex kucoin bingx htx aster mexc weex toobit phemex woo`; set to `all` for all 92 static request/response fixture exchanges),
`CANGJIE_WS_EXCHANGES` (curated default static WS fixture set `bitstamp coinbase kraken bitvavo bithumb bybit okx gate binance paradex foxbit blofin bit2me`; set to `all` for all 52),
`CANGJIE_ID_EXCHANGES` (default all 30 official brokerId exchanges: `binance okx cryptocom bybit kucoin kucoinfutures bitget mexc htx woo bingx phemex blofin hyperliquid coinbaseinternational coinbase woofipro xt paradex hashkey cryptomus derive modetrade backpack toobit weex foxbit bithumb extended bit2me`),
`CANGJIE_TEST_JOBS` (parallel exchange workers for `test-offline.sh`, default `1`),
`CJ_ALLOW_VERSION_MISMATCH=1` (skip the cjc version assertion).

- Printer / IR unit tests: `npm run test-cangjie` (`test.cangjie-printer.ts` +
  `test.ir-lowering.ts`); `npm run test-market-optimizations` also runs `test.market-defaults.ts`.
- Offline selftest covers Dict/precise/JSON, crypto vectors (SHA/HMAC/Keccak/Ed25519/secp256k1/
  P-256/RSA/JWT/msgpack/AES/PBKDF2), Starknet/dYdX protobuf encoders, WS URL guards, caches,
  `WsOrderBook`, `SyncDict`, long-integer JSON quoting and the MEXC binary protobuf decoder.
- Official base tests (`npm run test-base-rest-cangjie`): the runtime selftest plus the
  `ts/src/test/base` suite enabled by `tests.init.ts` (all 68 entries; 66 are auto-transpiled by
  `build/cangjieBaseTests.ts` into `cangjie/target/base_tests/gen/`, `test.cryptography` has a
  hand-written Cangjie equivalent in `cangjie/tests/base_test_manual.cj`; the Node/prototype
  specific `language_specific/test.languageSpecific` suite has a hand-written Cangjie
  counterpart covering its portable assertions — safeBalance, precisionFromString zero
  handling, wrong-typed bool option throwing — while reflection/local-server subtests do not
  apply). The transpiled tests run against
  `cangjie/tests/base_test_support.cj` (`assert` + `testSharedMethods.assertDeepEqual`/
  `exchangeProp`); all 68 tests pass locally.
- WS base tests (`npm run test-base-ws-cangjie`): the runtime selftest plus
  `cangjie/tests/base_ws_test_manual.cj`, a Cangjie-native suite covering WS URL guards
  (ws/wss only, loopback/private/IPv6 reserved rejection), `ArrayCache` / `ArrayCacheBySymbolById` /
  `ArrayCacheByOutcomeById` / `ArrayCacheBySymbolBySide` / `ArrayCacheByTimestamp` semantics,
  `WsOrderBook` snapshot/limit/stale-nonce/delta/reset plus `CountedOrderBook` and
  `IndexedOrderBook` sides, `WsClient` future reuse/resolve/reject/rejectAll/close/onPong,
  options/streaming/headers/cookies/protocols wiring, send throttling from `rateLimit`, and
  `Exchange.close` cache/client cleanup. All assertions pass locally.
- Static fixture runner reads the official `ts/src/test/static/{request,response}/<ex>.json` +
  `markets/<ex>.json` + `currencies/<ex>.json`, builds a per-exchange typed dispatcher with
  `build/cangjieTestDispatch.ts`, mocks `fetch` for response fixtures, compares URL/body/parsed
  result with `skipKeys`/`forceCheckKeys`/`disabled` semantics, honors the per-language/platform
  `disabled*` flags (apex and lighter are skipped like the other non-WASM backends), and emits
  the `[TEST_FAILURE]` / `[INFO][CANGJIE][TEST_SUCCESS]` markers `run-tests.js` expects. All 92
  fixture exchanges pass locally (90 executed, 7,477 request+response entries; apex/lighter
  skipped for parity with the other backends); the default CLI set is a curated 26-exchange
  subset and `CANGJIE_OFFLINE_EXCHANGES=all` / `test-offline.sh both all` runs the full set.
- Static WS fixture runner reads `ts/src/test/static/ws/<ex>.json`, builds the same per-exchange
  typed dispatcher, puts the client in mocked-transport mode (`setupMockTransport`), replays
  text/binary frames from `messages` through `routeMessage`, asserts `parsedResponse(s)` with
  `skipKeys` semantics and checks `sentMessages` frames (`sentSkipKeys`). All 52 WS fixture
  exchanges (399 entries across 36 methods) pass locally; CI runs the full 52 set via
  `npm run ws-tests-cangjie` (`CANGJIE_WS_EXCHANGES=all`).
- Unified-method runner executes the live public subset (`loadMarkets`, `fetchCurrencies`,
  `fetchTicker`, `fetchTickers`, `fetchOrderBook`, `fetchTrades`, `fetchOHLCV`, `fetchStatus`,
  `fetchTime`) through the same typed dispatcher and validates ticker/tickers/orderbook/trades/
  OHLCV/currencies/status/time structures (with retries, NotSupported skips and the same
  `[INFO] TESTING ...` / `TESTING DONE|FAILED` progress markers as `tests.ts`). Verified live on
  bitstamp, coinbase and kraken.
- `--idTests` verifies brokerId injection offline for all 30 official brokerId exchanges
  (bit2me, binance, okx, bybit, coinbase, cryptocom, kucoin, kucoinfutures, bitget, mexc, htx,
  woo, bingx, phemex, blofin, hyperliquid, coinbaseinternational, woofipro, xt, paradex, hashkey,
  cryptomus, derive, modetrade, backpack, toobit, weex, foxbit, bithumb, extended) — client order
  id prefixes, Referer/partner/source headers, request body fields (`params.broker_id`,
  `order_tag`, `brokerId`, `media`, `tag`, `referral_code`, ...) and the full Binance spot/swap/
  option/implicit API matrix; `--baseTests` routes to the runtime selftest and emits the
  base-test success markers (`--baseTests --ws` runs the WS base suite instead of the REST one).
- Per-exchange type check / staticlib build compiles the runtime list + the exchange's full
  inheritance chain (`*_api.cj`, `*.cj`, and `*_pro.cj` closure for pro).
- Live smoke is manual only (earlier smoke runs verified these against public WS endpoints):
  `CoincheckPro` `watchOrderBook/watchTrades`, `BinancePro` `watchOrderBook/watchTrades`,
  `OkxPro` `watchTicker/watchOrderBook`, `BybitPro` `watchTicker/watchTrades/watchOrderBook`,
  `MexcPro` `watchTrades/watchOrderBook` (binary protobuf channels). Re-run the smoke after
  runtime changes. Binance can use a larger heap (`cjHeapSize=2GB`) when loading all markets under
  concurrent watch calls. Live runs must take credentials from environment variables or
  `keys.local.json` only — never commit credentials.

### CI (`.github/workflows/cangjie.yml`)

Runs on `ubuntu-latest` on push/PR to `main`/`master` and `workflow_dispatch`. Steps:

1. `setup-node` 22 + `npm ci --include=dev`.
2. Install `libcurl4-openssl-dev`/`pkg-config` (preflight `curl-config --version`,
   `pkg-config --libs libcurl`).
3. Install Cangjie SDK 1.2.1 linux-x64 from the official archive into
   `$RUNNER_TOOL_CACHE/cangjie/1.2.1` (override URL with repository variable or secret
   `CANGJIE_SDK_URL`; no credentials are stored in the repo), verify `cjc --version` is 1.2.1.
4. `./build/utils/init_actions.sh`, then resolve the Cangjie scope: full transpile + `build-all.sh`
   when important files changed, on `master`, or when `cangjie/`, `package.json` or
   `package-lock.json` changed; otherwise scoped transpile/build for the touched exchanges
   (with a smoke set `bequant coincheck binance okx bybit mexc` when no exchange changed, because
   generated sources are gitignored and absent from a fresh checkout).
5. `npm run test-cangjie`, `npm run pre-transpile-cj`, REST + Pro transpile,
   `bash cangjie/scripts/selftest.sh`, `npm run test-base-rest-cangjie` (68 official base tests),
   `npm run test-base-ws-cangjie` (Cangjie-native WS base suite),
   static request/response fixtures
   (`npx tsx build/cangjieTranspiler.ts --all` + `npm run test-cangjie-offline` with
   `CANGJIE_OFFLINE_EXCHANGES=all`, `CANGJIE_TEST_JOBS=4`; all 92 fixture exchanges),
   static WS frame fixtures (`npx tsx build/cangjieTranspiler.ts --pro --all` +
   `npm run ws-tests-cangjie` with `CANGJIE_WS_EXCHANGES=all`; all 52 WS fixture exchanges),
   brokerId tests (`npx tsx build/cangjieTranspiler.ts $CANGJIE_ID_EXCHANGES` +
   `npm run id-tests-cangjie`; all 30 brokerId exchanges), then `build-all.sh` (full) or
   `build-exchange.sh <id>` (scoped, `timeout-minutes: 75` for the compile step; job timeout
   150 minutes; full runs can take ~105 minutes on a busy runner).
6. Upload the `cangjie/` tree (excluding `target/` and `cjpm.lock`) as the `cangjie-files` artifact.
7. Live public unified-method smoke: `node run-tests --cangjie coinbase kraken` (no credentials;
   transplies those two venues first so scoped runs also work).

Generated `src/*.cj` files are gitignored, so unlike the other backends this workflow does
**not** commit generated sources back to `master`; the artifact is the handoff (change the
gitignore policy first if auto-commit is wanted). `run-tests.js` has a `--cangjie` lane wired
for static request/response fixtures, live public unified methods and `--idTests`/`--baseTests`.

### Current test coverage / not yet covered

- Covered offline: printer/IR unit tests, runtime selftest, all 68 official base tests
  (66 transpiled + hand-written `testCryptography`/`testLanguageSpecific` portable checks), the
  Cangjie-native WS base suite (`test-base-ws-cangjie`),
  all 92 official static request/response fixture exchanges (90 executed + apex/lighter skipped
  for parity with the other non-WASM backends; 7,477 entries), all 52 static WS frame fixture
  exchanges (399 entries), brokerId (`--idTests`) for all 30 official brokerId exchanges, and
  per-exchange REST/Pro compile gates (184 generated REST+Pro static libraries compile with
  `build-all.sh`); `.github/workflows/cangjie.yml` runs the base tests, full static
  request/response (all 92 fixture exchanges), full static WS (all 52), and full brokerId
  suites on every Cangjie run.
- Covered live: CI runs a public unified-method smoke on coinbase and kraken
  (`loadMarkets` + fetch* subset, no credentials); local manual smoke also passes bitstamp
  (its `fetchTrades` endpoint can transiently return an empty hour), plus the Cangjie Pro WS
  smoke exchanges listed above.
- Not yet covered: the Node/prototype-only subtests of
  `language_specific/test.languageSpecific` (JS reflection, local HTTP/TLS servers), the official
  `ts/src/pro/test/base` suite is not auto-transpiled (it is largely native TS/JS tests; Cangjie
  runs its native equivalent in `tests/base_ws_test_manual.cj` instead), and wider live coverage
  (private endpoints / all exchanges / live WS loops remain manual).

- Static WS fixtures use `Client.setupMockTransport()`: no socket is opened, outgoing frames are
  recorded in `mockSentMessages`, and the test runner injects fixture frames through
  `routeMessage`. `Client.reusableFuture` returns the stored settled future (auth handlers keep it
  in `futures`) so follow-up watches reuse authentication; `AwaitAny` resolves a `FutureInterface`
  hidden behind `Any`.

## WebSocket / Pro runtime notes

- Transport: libcurl `curl_ws_send` / `curl_ws_recv` (`CURLOPT_CONNECT_ONLY = 2`) handles
  `wss://`; the receive loop runs in a `spawn` thread and polls with a 1 ms sleep because libcurl's
  WS receive API is non-blocking (`CURLE_AGAIN`). Text frames are decoded as UTF-8; binary
  frames arrive as `Array<Byte>` and are routed to `handleBinaryMessage` (MEXC protobuf uses this
  path via `DecodeMexcProto`).
- `Client` runs an application-level keep-alive loop calling the exchange's `ping(client)` hook
  at the `streaming.keepAlive` interval. Shared dictionaries (`client.futures/subscriptions/
  rejections`, `orderbooks`, `trades`, `tickers`, `clients`, ...) are `SyncDict` (Mutex-guarded
  `Dict`) because watch cores, receive/handler threads and user threads access them concurrently.
- `watch` / `watchMultiple` block on `FutureInterface`, which is resolved/rejected by the
  exchange's `handleMessage` / `handleListMessage` handlers through `client.resolve` /
  `client.reject`. `FutureInterface.waitResult()` polls with a 1 ms sleep.
- Incoming JSON is parsed with ccxt's long-integer quoting (`QuoteWsLongIntegers` for WS;
  `ParseJsonPrecise` for REST) so ids/prices above 2^53 keep their exact digits.
- `WsOrderBook` extends `Dict` (the package alias `OrderBook = WsOrderBook`), so it is usable as
  both the unified order-book structure and the websocket book. `ArrayCache*` and `OrderBookSide`
  implement `WsArrayLike`, which the runtime bridges (`AsArr`, `AsDictArr`, `Size`) unwrap.
- Caches, caches-by-symbol/id/side, and timestamp caches follow `ts/src/base/ws/Cache.ts`
  semantics (maxSize eviction, `getLimit`, clear counters, keyed merges).
- URLs are validated before dialing: only `ws://` / `wss://`; localhost (including trailing-dot
  forms), loopback, private and reserved literal hosts (IPv4 shorthand forms and IPv6 ranges) are
  rejected with the same shared host guard as the HTTP path.

## Platform limitations (explicit NotImplemented policy)

- **Lighter** (`lighter*` hooks) and **zkLink ZK** (`getZKContractSignatureObj`,
  `getZKTransferSignatureObj`) depend on upstream WASM modules (`zklighter` / zkLink contract
  signer). The Cangjie backend has no WASM execution platform, so these hooks fail fast with an
  explicit `NotSupported` message (`WasmPlatformUnsupported`) explaining the limitation rather
  than silently returning wrong signatures. Public REST/WebSocket endpoints remain available;
  signed operations must run from another CCXT language binding.
- Other generated exchanges whose signature path needs a runtime dependency the backend does not
  have follow the same rule: fail loud with `NotSupported` instead of returning stub data.

## Known backend notes

- The Cangjie runtime has no async/await: an async method is a `Future<T>`-returning wrapper that
  `spawn`s a synchronous core (`*.get()` is awaited in the body).
- HTTP requests are serialized behind a global mutex (`http.cj`) because the libcurl response
  buffer is process-wide; WS connections use their own `WsConnection` instances and do not block
  HTTP.
- `deepExtend` deep-merges nested dictionaries in place (shared references are kept for untouched
  sub-objects).
- Cangjie `as` always yields an `Option`: `(x as Any) is Cls` therefore tests the *Option wrapper*
  and is always `false` at runtime (cjc accepts it and only fails at runtime, verified on 1.2.1).
  The bare operand (`e is Cls` on a `catch (e: Exception)` parameter, even against an unrelated
  class) and an implicit widening (`let a: Any = e`, or passing through an `Any` parameter such as
  `OptToAny`) keep the runtime type. The printer relies on this for `x instanceof Cls`
  (`build/ir/printers/cangjie/expr.ts` `typeCheckExpr`); `selftest.cj` pins the behaviour
  (`instanceof.*`) so an SDK upgrade that changes it is caught. Never hand-write `(x as Any) is Cls`.
- **Cangjie 1.2.1 runtime SIGSEGV on `return` from a nested loop inside `try`.** When a function
  executes `return <expr>` from inside a doubly-nested loop (`for`/`while`, two or more levels)
  that sits inside a `try` block, the process dies with `SIGSEGV` (runtime `ScanEHTable`,
  independent of `spawn` and of the `catch` body; proven with a minimal probe: single-level loop
  return and nested-loop return outside `try` are both fine, and the non-matching path that never
  executes the `return` is fine). Avoid the shape in TS sources: keep only the request inside
  `try`/`catch` and hoist the lookup + `return` out of the `try` block (see
  `ts/src/whitebit.ts` `fetchOrder`: `let activeOrders: NullableList = undefined;` /
  `let executedById: NullableDict = undefined;` assigned inside `try`, searched and returned
  outside). Keep the search loops flat when possible; a single loop around the search inside
  `try` is safe, nested loops must be moved out of `try`. `build/` TypeScript AST tests and the
  Cangjie runtime tests will not catch this — it only crashes at execution time on the return
  path.
