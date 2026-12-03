# Cloud Agent 1 — Phase 1: Foundation, SQLite Cache & Data Proxies

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `fairbook_engineering_blueprint.md` — Full P1 technical specification
3. `BUILD_PLAN.md` — Phased roadmap
4. `ORCHESTRATOR.md` — Architectural & stack decisions
5. `MEMORY.md` — Current state and log
6. `FRICTION_LOG.md` — Known pitfalls and API guardrails

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Create branch `feat/phase-1-foundation` off `main`, push that branch, and open a Pull Request to `main` for the Orchestrator to review and merge.
- **Lab Repo Push:** You MAY push directly to `main` on `deyoungjohn/fairbook-lab` (after `git pull --rebase origin main`) to update `MEMORY.md`, `FRICTION_LOG.md`, and add your handoff file at `handoffs/agent-1-handoff.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, or `.env.local`. All CoinGecko and Helius API calls MUST run strictly server-side (`src/lib/*`, `src/app/api/*`).
- **Scope Lock:** Do NOT implement Phase 2+ features (no full ASC 820 valuation engine, no LP reconciler, no Merkle/Memo, no full UI dashboard yet). Keep Phase 1 rock-solid, cleanly typed, and well-tested.

---

## 3. Phase 1 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-1-foundation`)

### 3.1 Next.js 15 App Scaffold & Tooling
- Initialize **Next.js 15** (App Router, TypeScript strict mode, Tailwind CSS) in `fairbook/`.
- Install core Phase 1 dependencies:
  - `better-sqlite3` + `@types/better-sqlite3`
  - `@solana/web3.js`
  - `vitest` (test runner — add `"test": "vitest run"` and `"typecheck": "tsc --noEmit"` to `package.json`)
- Ensure `next.config.ts` marks `better-sqlite3` in `serverExternalPackages: ['better-sqlite3']` so Next.js App Router bundles cleanly.
- Ensure `.gitignore` ignores `.env*` (except `.env.example`), `*.db`, `*.sqlite`, `*.sqlite3`, `data/*.db`, `.next/`, `node_modules/`.
- Provide minimal placeholder `src/app/layout.tsx` and `src/app/page.tsx` (with the Fairbook header + accounting disclaimer footer) so `npm run build` passes cleanly.

### 3.2 Shared Types (`src/lib/types.ts`)
Define clean, exported TypeScript interfaces aligned with the blueprint:
- `TokenHoldingRaw` (mint, symbol, name, decimals, uiAmount, tokenProgram: `'spl-token' | 'token-2022'`, isTokenizedEquity)
- `PoolDepthSummary` (poolAddress, dexId, reserveUsd, volume24hUsd, priceUsd, anomalousTradeRatio)
- `EnrichedHolding` (extends raw holding with `priceUsd`, `spotUsd`, `volume24hUsd`, `usableDepthUsd`, `anomalousTradeRatio`, `topPool`, `coingeckoId`)
- `TreasuryApiResponse` (address, fetchedAt, valuationTimestamp, holdings: `EnrichedHolding[]`, totalSpotUsd, meta: `{ cacheHits, cacheMisses, providerWarnings }`)

### 3.3 SQLite Cache Layer (`src/lib/db.ts`)
Implement the exact blueprint schema using `better-sqlite3`:
```sql
CREATE TABLE IF NOT EXISTS cg_cache (
  cache_key TEXT PRIMARY KEY,
  payload_json TEXT NOT NULL,
  fetched_at INTEGER NOT NULL,
  ttl_seconds INTEGER NOT NULL -- 0 = immutable historical record
);

CREATE TABLE IF NOT EXISTS leaderboard_snapshots (
  address TEXT PRIMARY KEY,
  label TEXT NOT NULL,
  spot_usd REAL NOT NULL,
  larv_usd REAL NOT NULL,
  realizable_ratio REAL NOT NULL,
  level1_pct REAL NOT NULL,
  level2_pct REAL NOT NULL,
  level3_pct REAL NOT NULL,
  snapshot_json TEXT NOT NULL,
  updated_at INTEGER NOT NULL
);
```
- Support configurable DB path via `FAIRBOOK_DB_PATH` (default `./data/fairbook.db`; support `:memory:` for unit tests).
- Export helper functions: `getDb(dbPath?)`, `getCached<T>(key, nowSec?)`, `setCached<T>(key, payload, ttlSeconds, nowSec?)`, `withCache<T>(key, ttlSeconds, fetcher, nowSec?)`.
- When `ttl_seconds === 0`, cached entries NEVER expire (immutable historical data).

### 3.4 Server-Only CoinGecko Analyst REST Client (`src/lib/coingecko.ts`)
- Guard against client-side execution (throw if `typeof window !== 'undefined'`).
- Read `COINGECKO_API_KEY` from `process.env` and pass via header `x-cg-pro-api-key` to `https://pro-api.coingecko.com/api/v3`.
- Include lightweight retry/backoff on HTTP 429 / 5xx and pluggable `fetch` injection for unit testing.
- Implement cached methods matching the blueprint's TTL & credit discipline:
  1. `fetchSolanaTokensMulti(mints: string[])` -> `GET /onchain/networks/solana/tokens/multi/{addresses}` chunked into batches of **30** mints, TTL **600s** (10 min).
  2. `fetchCoinsMarkets(ids: string[])` -> `GET /coins/markets`, TTL **600s** (10 min).
  3. `fetchTokenPools(mint: string)` -> `GET /onchain/networks/solana/tokens/{address}/pools`, TTL **900s** (15 min).
  4. `fetchPoolAnomalousRatio(poolAddress: string)` -> `GET /onchain/networks/solana/pools/{pool}/trades?include_anomalous=true`, computes `anomalousCount / totalCount`, TTL **900s** (15 min).
  5. `fetchHistoricalPriceUsd(coinId: string, timestampSec: number)` -> `GET /coins/{id}/market_chart/range` (bucketed to nearest hour) or `/coins/{id}/history`, TTL **0** (permanent immutable cache).
  6. `fetchPublicTreasuries(coinId: 'solana' | 'bitcoin')` -> `GET /companies/public_treasury/{coin_id}`, TTL **21600s** (6 hours).
  7. `fetchPoolLiquidityEvents(poolAddress: string)` -> `GET /onchain/networks/solana/pools/{pool}/liquidity_events` (to be invoked ONLY through Phase 3's DEX/date gate; document this in JSDoc).

### 3.5 Helius DAS Scanner (`src/lib/helius.ts`)
- Read `HELIUS_API_KEY` from `process.env` (construct Helius RPC URL `https://mainnet.helius-rpc.com/?api-key=${apiKey}`).
- Implement `fetchWalletHoldings(walletAddress: string)`:
  - Validates Solana base58 public key via `new PublicKey(walletAddress)`.
  - Calls Helius DAS `getAssetsByOwner` with `displayOptions: { showFungible: true, showNativeBalance: true }` (with pagination up to reasonable cap) to retrieve native SOL, SPL tokens, and Token-2022 balances.
  - Normalizes into `TokenHoldingRaw[]` (filtering zero balances, tagging `isTokenizedEquity` using `data/tokenized-equities.json`).
  - Pluggable `fetch` injection for deterministic unit testing without live keys.
- Export a typed stub `parseHeliusLpTransactions(walletAddress: string, poolAddress: string)` (to be fleshed out in Phase 3) so Phase 1 compiles cleanly.

### 3.6 Static Registries (`data/`)
- `data/dao-watchlist.json` — 12–15 well-known, verifiable public Solana DAO / ecosystem / Squads treasury addresses (with `address`, `label`, `category`, `notes`). Clearly mark any address if verified from public Solana docs/explorers.
- `data/tokenized-equities.json` — Verified tokenized US equity mint registry on Solana (e.g., `TSLAx`, `SPYx`, `AAPLx`, `NVDAx`, `QQQx` / Ondo, xStocks, Backpack, Securitize) with `mint`, `symbol`, `name`, `issuer`, `underlyingTicker`, `coingeckoId`.

### 3.7 Base Treasury API Route (`src/app/api/treasury/[address]/route.ts`)
- `GET /api/treasury/[address]`
- Validates `[address]` as a valid Solana `PublicKey` (returns HTTP `400` with JSON error if invalid).
- Fetches holdings via `fetchWalletHoldings(address)`.
- Batch-enriches prices via `fetchSolanaTokensMulti` (chunks of 30).
- For non-dust holdings (`spotUsd > 100`), fetches top pool depth (`fetchTokenPools`) and anomalous trade ratio (`fetchPoolAnomalousRatio`) on the top pool, respecting credit discipline.
- Returns `TreasuryApiResponse` JSON. Handles missing API keys gracefully with a clear `503` JSON error message (never leaking env values).

### 3.8 Unit Tests (`tests/cache-and-proxy.test.ts`)
Write thorough Vitest unit tests (running completely offline with `:memory:` SQLite and mocked `fetch`):
- SQLite cache: miss -> set -> hit, TTL expiration, `ttl_seconds = 0` never expires.
- `fetchSolanaTokensMulti`: verifies 65 mints are chunked into 3 API calls (30 + 30 + 5) and cached properly.
- `fetchPoolAnomalousRatio`: verifies `anomalousCount / totalCount` math and zero-trade edge case.
- `fetchWalletHoldings`: verifies native SOL + SPL + Token-2022 parsing and `isTokenizedEquity` tagging.
- `GET /api/treasury/[address]`: verifies invalid Solana address returns `400`, and valid address returns enriched JSON without querying pool depth for dust holdings (`<= $100`).

---

## 4. Verification & Completion Checklist

Before finishing:
1. In `fairbook` (on branch `feat/phase-1-foundation`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures
   - `npm run build` passes with 0 errors
   - Secret scan confirms zero API keys or `.env.local` tracked
2. Push `feat/phase-1-foundation` to `origin` and open a PR targeting `main` on `deyoungjohn/fairbook`.
3. In `fairbook-lab` (on `main`, after `git pull --rebase origin main`):
   - Append your Phase 1 summary & PR link to `MEMORY.md`
   - Log any bugs/quirks encountered in `FRICTION_LOG.md`
   - Create `handoffs/agent-1-handoff.md` with PR URL, commands run, test results, and notes for Phase 2 (Agent 2)
   - Commit and push to `fairbook-lab` `main`.
