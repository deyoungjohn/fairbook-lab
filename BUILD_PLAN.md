# Fairbook — Phased Build Plan (`BUILD_PLAN.md`)

**Source Blueprint:** [`fairbook_engineering_blueprint.md`](./fairbook_engineering_blueprint.md)  
**Target Event:** Long Tail: a CoinGecko API Hackathon on Solana (Analytics, Data & Media track)  
**Build Window:** Dec 2 – Dec 15, 2026 (13 days)

---

## Overview

| Phase | Target Dates | Owner | Branch (`fairbook`) | Core Deliverable |
|---|---|---|---|---|
| **Phase 1** | Dec 3 | Agent 1 (Cloud) | `feat/phase-1-foundation` | Next.js 15 scaffold, SQLite cache (`db.ts`), CoinGecko Analyst proxy (`coingecko.ts`), Helius DAS scanner (`helius.ts`), seed data, `GET /api/treasury/[address]` base enrichment |
| **Phase 2** | Dec 4–5 | Agent 2 | `feat/phase-2-valuation-engine` | `market-hours.ts` (2026 NYSE holidays + ET hours), `valuation.ts` (ASC 820 L1/L2/L3, LARV haircut, dust quarantine, lock override), `tests/valuation.test.ts` |
| **Phase 3** | Dec 6–7 | Agent 3 | `feat/phase-3-lp-reconciler` | `lp-reconciler.ts` (strict DEX/date gate + Helius/CG-history fallback, FIFO/Weighted Avg), `GET /api/lp-basis`, `tests/lp-reconciler.test.ts` |
| **Phase 4** | Dec 8–9 | Agent 4 | `feat/phase-4-workstation-ui` | `/treasury/[address]` workstation, `LarvWaterfallChart`, `HoldingsAsc820Table`, `LpCostBasisTable`, weekend-close & lock toggles, `export.ts` (CSV/PDF/JSON) |
| **Phase 5** | Dec 10–11 | Agent 5 | `feat/phase-5-merkle-memo-verify` | `merkle.ts`, `memo.ts`, Wallet Adapter (`AttestMemoButton`), `GET /api/verify/[txSig]`, `/verify/[txSig]` 1-byte tamper test, `tests/merkle.test.ts` |
| **Phase 6** | Dec 12–13 | Agent 6 | `feat/phase-6-leaderboard` | `GET /api/leaderboard`, pre-cached 12–15 DAO watchlist + CoinGecko Public Treasuries benchmark, `/` landing page (`LeaderboardTable`, OG/Share insight card) |
| **Phase 7** | Dec 14–15 | Orchestrator / QA | `chore/phase-7-qa-submission` | Fresh-clone verification, secret scan, mainnet live memo test, README polish, 3-min demo video & Superteam submission |

---

## Detailed Phase Breakdown

### Phase 1: Foundation, SQLite Cache & Data Proxies (Agent 1)
**Goal:** Stand up the Next.js 15 TypeScript app, SQLite caching layer, server-only CoinGecko Analyst REST client, Helius DAS token scanner, static registries, and the initial `GET /api/treasury/[address]` route.
- **Files to create in `fairbook`:**
  - Project config: `package.json`, `tsconfig.json`, `next.config.ts`, `tailwind.config.ts`, `vitest.config.ts`, `.env.example`, `.gitignore`, `README.md`
  - `src/lib/db.ts` — SQLite schema (`cg_cache`, `leaderboard_snapshots`) via `better-sqlite3` with TTL support (`ttl_seconds = 0` for immutable records)
  - `src/lib/coingecko.ts` — Server-only Analyst REST client (`x-cg-pro-api-key`), rate-limit/retry guard, SQLite cache wrapper:
    - Batch token prices + 24h vol: `GET /onchain/networks/solana/tokens/multi/{addresses}` (chunks of 30) + `GET /coins/markets`
    - Pool depth discovery: `GET /onchain/networks/solana/tokens/{address}/pools` & `GET /onchain/pools/megafilter`
    - Anomalous trade ratio: `GET /onchain/networks/solana/pools/{pool}/trades?include_anomalous=true`
    - Historical pricing: `GET /coins/{id}/market_chart/range` & `GET /coins/{id}/history` (cached permanently with `ttl_seconds = 0`)
    - Public treasuries benchmark: `GET /companies/public_treasury/{coin_id}` (6h TTL)
  - `src/lib/helius.ts` — Helius DAS `getAssetsByOwner` SPL + Token-2022 balance scanner + placeholder/typed interface for Enhanced Transactions LP parser
  - `src/lib/types.ts` — Shared TypeScript interfaces for holdings, pools, valuations, LP events, and certificates
  - `data/dao-watchlist.json` — 12–15 verified public Solana DAO & Squads treasury addresses
  - `data/tokenized-equities.json` — Verified tokenized US equity mint registry (`TSLAx`, `SPYx`, etc. across Ondo, xStocks, Backpack, Securitize)
  - `src/app/api/treasury/[address]/route.ts` — Validates Solana pubkey, fetches SPL + Token-2022 balances via Helius, enriches with CoinGecko prices, pool depth, and anomalous ratio, returns structured JSON (server-only, zero key leakage)
  - Minimal `src/app/layout.tsx` and `src/app/page.tsx` placeholder so `npm run build` succeeds cleanly
  - `tests/cache-and-proxy.test.ts` — Unit tests for SQLite cache hit/expiry/immutable TTL, 30-address batch chunking, and Helius/CoinGecko client mocking
- **Exit Criteria:**
  - `npx tsc --noEmit`, `npm test`, and `npm run build` all pass cleanly.
  - Zero API keys in client bundle or git history.
  - `GET /api/treasury/[address]` returns properly structured enriched holdings JSON (verified with mocked tests + live-key ready).

---

### Phase 2: ASC 820 Valuation Engine & Market Hours
**Goal:** Implement deterministic ASC 820 classification, LARV slippage haircuts, dust quarantine, lockup override, and US equity off-hours downgrade.
- **Files:**
  - `src/lib/market-hours.ts` — `isUsEquityMarketClosed(valuationDate)` with 2026 NYSE holidays and 09:30–16:00 ET window
  - `src/lib/valuation.ts` — Deterministic 6-step classifier + LARV formula + `policy_hash` (16-char SHA-256 of thresholds)
  - Update `src/app/api/treasury/[address]/route.ts` to run `valuation.ts` and support `?at=<ISO timestamp>` and `?locked=<mint1,mint2>`
  - `tests/valuation.test.ts` — Full coverage: dust quarantine, Level 3 lock override, illiquid floor, Saturday/holiday/after-hours `TSLAx`/`SPYx` Level 1 -> Level 2 downgrade, anomalous trade ratio + thin depth haircut math, Level 1 active principal market
- **Exit Criteria:** All tests in `tests/valuation.test.ts` pass; policy hash is deterministic.

---

### Phase 3: DEX-Gated LP Cost-Basis Reconciler
**Goal:** Implement zero-HTTP-400 LP cost-basis reconciliation with FIFO and Weighted Average accounting.
- **Files:**
  - `src/lib/lp-reconciler.ts` — Strict gate (`meteora-damm-v2` / `pumpswap` AND `ts >= 2026-05-01T00:00:00Z`) -> CoinGecko `/liquidity_events`; all else -> Helius Enhanced Transactions + CoinGecko historical pricing; FIFO & Weighted Average basis calculator
  - Complete `parseHeliusLpTransactions` in `src/lib/helius.ts`
  - `src/app/api/lp-basis/route.ts`
  - `tests/lp-reconciler.test.ts` — Asserts zero `/liquidity_events` calls for Raydium, Orca, or pre-May 2026 pools; asserts `pricingSource` badges and FIFO vs Weighted Average math
- **Exit Criteria:** `tests/lp-reconciler.test.ts` passes with 100% gate enforcement.

---

### Phase 4: Treasury Workstation UI & Audit Pack Export
**Goal:** Build the interactive `/treasury/[address]` workstation and GAAP/IFRS export utilities.
- **Files:**
  - `src/lib/export.ts` — GAAP/IFRS CSV, printable PDF/HTML audit-pack, and `fairbook-audit-proof.json` export with accounting disclaimer footer
  - `src/components/LarvWaterfallChart.tsx` — Spot NAV -> Dust/Spam -> Anomalous -> Thin Depth -> Locked -> LARV waterfall
  - `src/components/HoldingsAsc820Table.tsx` — Level 1/2/3 badges, `is_anomalous` flag, off-hours equity note, live `"Mark as Locked/Vesting (Level 3)"` toggle (<50ms client recompute), isolated Spam/Dust tab
  - `src/components/LpCostBasisTable.tsx` — Source badges (`CG Liquidity Events` emerald, `Helius RPC + CG History` slate) with scope tooltip
  - `src/app/treasury/[address]/page.tsx` — Valuation timestamp picker, *"Test Weekend Close"* button, FIFO/Weighted Avg toggle, export buttons
- **Exit Criteria:** Interactive toggles update KPIs & waterfall in <50ms; CSV & JSON proof download cleanly; accounting disclaimer present.

---

### Phase 5: Salted Merkle Tree, Mainnet Solana Memo & Verifier
**Goal:** Implement cryptographic proof generation, mainnet `spl-memo` attestation, and interactive 1-byte tamper verification.
- **Files:**
  - `src/lib/merkle.ts` — Canonical sorted-key JSON serializer, 32-byte per-period nonce salting, SHA-256 Merkle tree (Node + Web Crypto compatible)
  - `src/lib/memo.ts` — `FairbookMemoCert` (<260 bytes) builder & parser using `@solana/spl-memo`
  - `src/components/WalletProvider.tsx` & `src/components/AttestMemoButton.tsx` — Phantom/Solflare/Backpack adapter, signs & submits `spl-memo` tx, links Solscan + `/verify/[txSig]`
  - `src/app/api/verify/[txSig]/route.ts` — Fetches mainnet tx via RPC, parses memo JSON, returns signer pubkey + block time
  - `src/app/verify/[txSig]/page.tsx` — Drag-and-drop proof verifier + browser Web Crypto recomputation + **"Simulate 1-Byte Tamper"** button
  - `tests/merkle.test.ts` — Deterministic root + 1-byte tamper mismatch assertion
- **Exit Criteria:** `tests/merkle.test.ts` passes; live mainnet `spl-memo` tx verified on Solscan and `/verify/[txSig]`.

---

### Phase 6: Public Solana DAO Spot-vs.-LARV Leaderboard
**Goal:** Build the shareable landing page (`/`) comparing 12–15 Solana DAOs and CoinGecko Public Treasuries benchmarks.
- **Files:**
  - `src/app/api/leaderboard/route.ts` — Serves pre-cached `leaderboard_snapshots` + `GET /companies/public_treasury/{coin_id}` corporate benchmarks
  - `src/components/LeaderboardTable.tsx` — Sortable DAO table with Realizable Ratio bars, ASC 820 L1/L2/L3 distribution, Anomalous flags, Copy Insight Card button
  - `src/app/page.tsx` — Hero wallet search bar, 1-click sample DAOs, headline Spot-vs.-LARV insight banner, DAO vs Corporate benchmark tabs
  - Seed/refresh script `scripts/refresh-leaderboard.ts` to populate SQLite snapshots
- **Exit Criteria:** Landing page loads in <500ms from SQLite cache; 12–15 DAOs populated; shareable insight card works.

---

### Phase 7: QA, Security Audit & Hackathon Submission
**Goal:** Final verification, live deployment, and submission package before Dec 15, 2026.
- Fresh-clone test (`git clone` -> `npm install` -> `npm run build` -> `npm test`).
- Full secret scan (`git log -p` / `git grep`) confirming zero leaked API keys.
- Record <= 3-minute demo video following blueprint script.
- Submit live URL, public `fairbook` GitHub repo, and video on Superteam Earn.
