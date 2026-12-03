# Fairbook — Friction Log (`FRICTION_LOG.md`)

Log every bug, wrong assumption, API quirk, build error, or unexpected constraint encountered during the build—along with the root cause and exact fix—so subsequent agents never hit the same issue twice.

---

## Entry Template (`Order.md` Standard)

```markdown
### FL-XXX — Short Descriptive Title
- **Date / Agent:** YYYY-MM-DD / <Agent>
- **Category:** Bug | Wrong Assumption | API Quirk | Tooling | Env
- **Symptom / Wrong Assumption:** What failed or what we assumed incorrectly.
- **Root Cause:** Why it happened.
- **Fix / Guardrail:** Exact fix applied and how to prevent recurrence.
```

---

## Pre-Logged Known API & Environment Guardrails

### FL-001 — CoinGecko `/liquidity_events` Returns HTTP 400 on Unsupported DEXes & Pre-May 2026 Pools
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** API Quirk
- **Symptom / Wrong Assumption:** Assuming `/onchain/networks/solana/pools/{pool}/liquidity_events` works for all Solana DEX pools (Raydium, Orca, etc.) or historical dates before May 2026.
- **Root Cause:** CoinGecko's Solana `/liquidity_events` endpoint only covers `meteora-damm-v2` and `pumpswap` starting `2026-05-01T00:00:00Z`. Calling it outside that scope returns HTTP 400.
- **Fix / Guardrail:** Strictly gate `/liquidity_events` behind `dex_id ∈ {'meteora-damm-v2', 'pumpswap'} && timestamp >= 2026-05-01T00:00:00Z`. Route all other LP positions through Helius Enhanced Transactions + CoinGecko historical pricing (`/coins/{id}/market_chart/range` or `/coins/{id}/history`).

### FL-002 — CoinGecko Webhooks Disabled on Free Analyst Key
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** API Quirk
- **Symptom / Wrong Assumption:** Relying on `cg.coin.price.moved` webhooks for live updates.
- **Root Cause:** Webhooks are disabled by default on the hackathon Analyst API tier.
- **Fix / Guardrail:** Zero webhooks in P1. Use on-demand Analyst REST endpoints backed by SQLite caching (`cg_cache` + `leaderboard_snapshots`).

### FL-003 — Nested `fairbook/` Git Repository, `.worktrees/`, and `.bundles/` Inside `fairbook-lab/`
- **Date / Agent:** 2026-12-03 / Orchestrator
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Running `git add .` in `fairbook-lab/` could accidentally add `fairbook/` as an embedded gitlink/submodule or commit worktree/bundle artifacts.
- **Root Cause:** `fairbook/`, `.worktrees/`, and `.bundles/` live inside `fairbook-lab/` locally.
- **Fix / Guardrail:** Added `fairbook/`, `.worktrees/`, and `.bundles/` to `fairbook-lab/.gitignore`.

### FL-004 — Vitest CJS `require()` of ESM `uuid` Inside `@solana/web3.js` / `rpc-websockets` on Node 18
- **Date / Agent:** 2026-12-03 / Agent 1
- **Category:** Tooling
- **Symptom / Wrong Assumption:** Running `npm test` (Vitest 3 on Node v18.20.4) threw `Error: require() of ES Module .../rpc-websockets/node_modules/uuid/dist-node/index.js from .../rpc-websockets/dist/index.cjs not supported`.
- **Root Cause:** `@solana/web3.js` CJS entry requires `rpc-websockets/dist/index.cjs`, which in turn calls `require()` on a nested ESM-only `uuid` v11+ package that Node 18 cannot `require()` synchronously.
- **Fix / Guardrail:** Aliased `@solana/web3.js` to `node_modules/@solana/web3.js/lib/index.esm.js` in `vitest.config.ts` (`resolve.alias`). Next.js 15's bundler already handles this cleanly, and aliasing in Vitest keeps all unit tests fast and compatible on Node 18+.

### FL-005 — `better-sqlite3` Native Bindings Missing After Initial `npm install` on Node 18
- **Date / Agent:** 2026-12-03 / Agent 1
- **Category:** Env
- **Symptom / Wrong Assumption:** Vitest tests calling `new Database(':memory:')` failed with `Could not locate the bindings file` for `better_sqlite3.node`.
- **Root Cause:** Initial `npm install` did not compile or link the `better_sqlite3.node` native addon for Node v18.20.4 (`node-v108-linux-x64`).
- **Fix / Guardrail:** Ran `npm rebuild better-sqlite3` (requires `python3`, `make`, `g++`), which built the native addon cleanly. Orchestrator / fresh-clone QA should note `npm rebuild better-sqlite3` if prebuilds are absent for the host Node ABI.

### FL-006 — Client Components Must Not Import `calculateLpCostBasis` from Server-Bound `lp-reconciler.ts`
- **Date / Agent:** 2026-12-03 / Agent 1
- **Category:** Tooling
- **Symptom / Wrong Assumption:** `src/lib/lp-reconciler.ts` imports `coingecko.ts` and `helius.ts` (which depend on `better-sqlite3` in `db.ts`), so importing `calculateLpCostBasis` directly into `'use client'` components like `LpCostBasisTable.tsx` would pull server-only `better-sqlite3` into the Next.js client bundle.
- **Root Cause:** Pure cost-basis math (`calculateLpCostBasis`) was co-located with server-only API fetchers (`reconcileLpPosition`).
- **Fix / Guardrail:** Extracted `calculateLpCostBasis` into pure, browser-safe `src/lib/lp-cost-basis.ts` and re-exported it from `src/lib/lp-reconciler.ts` for backwards compatibility. Phase 5–6 client components should similarly import only pure modules (`valuation.ts`, `market-hours.ts`, `lp-cost-basis.ts`, `export.ts`, `merkle.ts`).

### FL-007 — `globalThis.crypto` Undefined in Node 18 Vitest / SSR Runtime
- **Date / Agent:** 2026-12-03 / Agent 1
- **Category:** Env
- **Symptom / Wrong Assumption:** Calling `globalThis.crypto.subtle.digest` and `globalThis.crypto.getRandomValues` in `src/lib/merkle.ts` threw `TypeError: Cannot read properties of undefined` under Vitest on Node v18.20.4.
- **Root Cause:** `globalThis.crypto` became a global by default in Node 19+; on Node 18, Web Crypto lives at `require('node:crypto').webcrypto` unless `--experimental-global-webcrypto` is passed.
- **Fix / Guardrail:** Added `getWebCrypto()` in `src/lib/merkle.ts` that uses `globalThis.crypto` in browsers / Node 19+ and falls back to `await import(/* webpackIgnore: true */ 'node:crypto')` -> `webcrypto` on Node 18, keeping `merkle.ts` 100% browser-safe for Next.js client components and passing on Node 18.
