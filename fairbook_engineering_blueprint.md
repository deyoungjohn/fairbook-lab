# Fairbook — Engineering Blueprint (P1 Hackathon Build)

**Target Event:** Long Tail: a CoinGecko API Hackathon on Solana (Superteam Earn x CoinGecko API)  
**Target Track:** Analytics, Data & Media with CoinGecko Data  
**Build Window:** Dec 2 – Dec 15, 2026 (13 days)  
**One-Line Spec:** Audit-grade **FASB ASU 2023-08 / ASC 820** fair-value classification, Alameda-proof **Liquidity-Adjusted Realizable Value (LARV)** haircuts, DEX-gated LP cost-basis reconciliation, and mainnet **Solana Memo** Merkle-anchored NAV certificates for Solana DAOs, startups, and digital-asset treasuries.

---

## 1. Scope Lock & Judging-Pitfall Guardrails

Every P1 architectural choice below directly eliminates the failure modes identified during judging review:

| Pitfall / Risk | P1 Engineering Resolution | Deferred to P2 |
|---|---|---|
| `/liquidity_events` returns **HTTP 400** on Raydium/Orca & pre-May 2026 pools | Strict DEX/date gate: call `/liquidity_events` **only** when `dex_id` is `meteora-damm-v2` or `pumpswap` AND `timestamp >= 2026-05-01T00:00:00Z`. All Raydium, Orca, and pre-May 2026 LP positions parse token deltas & timestamps via **Helius Enhanced Transactions / Solana RPC** and price them via CoinGecko's 2013+ historical endpoints (`/coins/{id}/market_chart/range` or `/coins/{id}/history`). | Kamino/Drift LP & margin position adapters |
| CoinGecko **Webhooks** disabled by default on free Analyst key | Zero Webhooks in P1. Every P1 workflow (leaderboard, period-close valuation, LARV waterfall, LP cost basis, Merkle attestation) runs on-demand via standard Analyst REST endpoints. | Continuous `cg.coin.price.moved` & `cg.coin.info.updated` covenant alerts (after support approval) |
| Custom mainnet **Anchor** program adds Rust/rent/deployment risk in 13 days | Publish `{v, app, period_id, merkle_root, spot_usd, larv_usd, policy_hash}` via a signed **Solana Memo Program** (`@solana/spl-memo`) transaction on mainnet (~10 lines TypeScript, ~$0.0005 fee, zero program rent, identical Solscan proof & 1-byte tamper test). | Custom Anchor `NavRegistry` PDA for composable onchain reads |
| **Streamflow SDK** & **x402 API** bloat P1 scope | Replace Streamflow indexing with a **"Mark as Locked/Vesting (Level 3)"** UI toggle per holding (reflected live in totals, waterfall, and Merkle leaves). Invest saved bandwidth into a polished **Public Solana DAO Spot-vs.-LARV Leaderboard**. | Automated Streamflow SDK lockup indexer; x402 ($0.005 USDC) auditor/agent verification API |
| Off-hours tokenized equity valuation inaccuracy | **20-line US market-hours check:** automatically downgrade tokenized US equities (`TSLAx`, `SPYx`, etc.) from **ASC 820 Level 1 → Level 2** on weekends and after-hours (outside 09:30–16:00 ET, plus NYSE holidays) with an explicit off-hours spread note. | Live weekday CEX-vs.-onchain basis feed via WebSockets |

---

## 2. System Architecture & Tech Stack

**Single-Repo Stack (zero Rust build chain, zero separate background workers):**
- **Framework:** Next.js 15 (App Router, TypeScript, Tailwind CSS, Recharts/Tremor for the Spot-vs.-LARV waterfall)
- **Database / Cache:** SQLite via `better-sqlite3` (or Turso/Postgres on Vercel) — caches immutable historical daily/hourly prices permanently and caches live pool/depth/leaderboard snapshots for 15 minutes to stay well under the 500k Analyst credit limit.
- **Solana Client:** `@solana/web3.js`, `@solana/spl-memo`, `@solana/wallet-adapter-react` (Phantom, Solflare, Backpack)
- **Data Providers (Server-Only Proxy):** CoinGecko Analyst REST API (`x-cg-pro-api-key`) + Helius Enhanced Transactions / DAS API (`getAssetsByOwner`)

### Repository Layout

```text
fairbook/
├── src/
│   ├── app/
│   │   ├── layout.tsx                        # WalletProvider + top nav (Leaderboard | Audit Wallet | Verify)
│   │   ├── page.tsx                          # Public Solana DAO Spot-vs.-LARV Leaderboard + wallet search bar
│   │   ├── treasury/[address]/page.tsx       # Main Workstation: KPIs, Waterfall, ASC 820 Table, LP Basis, Attest
│   │   ├── verify/[txSig]/page.tsx           # Public Auditor Verifier + interactive 1-byte tamper test
│   │   └── api/
│   │       ├── leaderboard/route.ts          # Cached Solana DAO & CoinGecko Public Treasuries rankings
│   │       ├── treasury/[address]/route.ts   # Full valuation + ASC 820 + LARV + Merkle tree JSON
│   │       ├── lp-basis/route.ts             # DEX-gated /liquidity_events + Helius/CG-history fallback
│   │       └── verify/[txSig]/route.ts       # Fetches mainnet Solana Memo tx + signer verification
│   ├── lib/
│   │   ├── coingecko.ts                      # Server-only Analyst REST client, rate limiter & SQLite cache
│   │   ├── helius.ts                         # DAS token/LP scanner + Raydium/Orca LP tx parser
│   │   ├── market-hours.ts                   # 20-line US equity market hours + 2026 NYSE holiday calendar
│   │   ├── valuation.ts                      # ASC 820 Level 1/2/3 engine + LARV slippage haircut math
│   │   ├── lp-reconciler.ts                  # DEX-gated LP cost-basis reconciler (FIFO / Weighted Avg)
│   │   ├── merkle.ts                         # Canonical JSON serializer, salted SHA-256 Merkle tree & verifier
│   │   ├── memo.ts                           # ~10-line Solana Memo mainnet attestation builder & parser
│   │   └── export.ts                         # GAAP/IFRS CSV & printable PDF audit-pack generator
│   └── components/
│       ├── LeaderboardTable.tsx              # Shareable DAO Spot-vs.-LARV table with Realizable Ratio bars
│       ├── LarvWaterfallChart.tsx            # Spot NAV -> Dust/Spam -> Anomalous -> Thin Depth -> Locked -> LARV
│       ├── HoldingsAsc820Table.tsx           # Level 1/2/3 badges, off-hours notes, "Mark as Locked" toggle
│       ├── LpCostBasisTable.tsx              # Source-badged LP history (CG Liquidity Events vs RPC + CG History)
│       └── AttestMemoButton.tsx              # Signs & sends Solana Memo tx, links Solscan + /verify/[txSig]
├── data/
│   ├── dao-watchlist.json                    # 12–15 verified public Solana DAO & Squads treasury addresses
│   └── tokenized-equities.json               # Verified mint registry (Ondo, xStocks, Backpack, Securitize)
├── tests/
│   ├── valuation.test.ts                     # Unit tests: ASC 820, weekend downgrade, LARV haircut, dust filter
│   ├── lp-reconciler.test.ts                 # Unit tests: DEX gate (meteora-damm-v2/pumpswap vs Raydium/Orca)
│   └── merkle.test.ts                        # Unit tests: deterministic root + 1-byte tamper failure assertion
├── .env.example                              # COINGECKO_API_KEY, HELIUS_API_KEY, NEXT_PUBLIC_SOLANA_RPC_URL
└── README.md                                 # Setup, CoinGecko endpoint map, DEX coverage note, verification guide
```

---

## 3. CoinGecko Analyst API Usage & Caching Strategy

All CoinGecko calls run strictly inside Next.js Route Handlers (`src/app/api/*`)—never in the browser.

| Fairbook Feature | CoinGecko Analyst Endpoint | Cache TTL | Credit Discipline |
|---|---|---|---|
| Current SPL & tokenized-stock prices + 24h vol | `GET /onchain/networks/solana/tokens/multi/{addresses}` (batch up to 30 mints) + `GET /coins/markets` | 10 min | 1 call per 30 tokens; avoids per-token fan-out |
| Pool depth & liquidity discovery | `GET /onchain/networks/solana/tokens/{address}/pools` & `GET /onchain/pools/megafilter` | 15 min | Query only non-dust holdings (> $100 spot) |
| Anomalous / wash-trade ratio | `GET /onchain/networks/solana/pools/{pool}/trades?include_anomalous=true` | 15 min | Compute `anomalousCount / totalCount` on top pool per Level 2 candidate |
| DEX-gated LP cost basis (Meteora DAMM v2 & PumpSwap, >= 2026-05-01) | `GET /onchain/networks/solana/pools/{pool}/liquidity_events` | Immutable for past timestamps | Strictly gated by `dex_id` + date to guarantee zero HTTP 400s |
| Fallback LP & point-in-time historical pricing (Raydium, Orca, pre-May 2026, period close) | `GET /coins/{id}/market_chart/range` (hourly/daily) or `GET /coins/{id}/history` | Permanent (immutable past data) | Bucket timestamps to nearest hour/day in SQLite |
| Corporate peer benchmark | `GET /companies/public_treasury/{coin_id}` (`solana`, `bitcoin`) | 6 hours | Benchmarks DAO LARV ratios alongside public-company treasuries |

**SQLite Cache Schema (`src/lib/db.ts`):**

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

---

## 4. Core Module Specifications & Implementation Patterns

### 4.1 DEX-Gated LP Cost-Basis Reconciler (`src/lib/lp-reconciler.ts`)

```ts
export type LpPricingSource = 'coingecko_liquidity_events' | 'helius_rpc_plus_cg_history';

const CG_LIQUIDITY_EVENTS_DEXES = new Set(['meteora-damm-v2', 'pumpswap']);
const CG_LIQUIDITY_EVENTS_MIN_TS = Math.floor(Date.parse('2026-05-01T00:00:00Z') / 1000);

export interface LpPositionInput {
  walletAddress: string;
  poolAddress: string;
  dexId: string;           // e.g. 'meteora-damm-v2' | 'pumpswap' | 'raydium' | 'orca'
  firstDepositTs: number;  // Unix seconds
}

export interface NormalizedLpEvent {
  txHash: string;
  timestamp: number;
  kind: 'add' | 'remove';
  tokenASymbol: string;
  tokenAAmount: number;
  tokenBSymbol: string;
  tokenBAmount: number;
  totalUsdValue: number;
  pricingSource: LpPricingSource;
}

export async function reconcileLpPosition(pos: LpPositionInput): Promise<NormalizedLpEvent[]> {
  const supportsCgEvents =
    CG_LIQUIDITY_EVENTS_DEXES.has(pos.dexId) && pos.firstDepositTs >= CG_LIQUIDITY_EVENTS_MIN_TS;

  if (supportsCgEvents) {
    const raw = await fetchCgLiquidityEvents(pos.poolAddress, pos.walletAddress);
    return raw.map(ev => ({
      txHash: ev.tx_hash,
      timestamp: ev.block_timestamp,
      kind: ev.kind,
      tokenASymbol: ev.token_a_symbol,
      tokenAAmount: Number(ev.token_a_amount),
      tokenBSymbol: ev.token_b_symbol,
      tokenBAmount: Number(ev.token_b_amount),
      totalUsdValue: Number(ev.volume_in_usd),
      pricingSource: 'coingecko_liquidity_events',
    }));
  }

  // Fallback for Raydium, Orca, Meteora DLMM v1, or any pre-2026-05-01 LP activity
  const rpcEvents = await parseHeliusLpTransactions(pos.walletAddress, pos.poolAddress);

  return Promise.all(
    rpcEvents.map(async ev => {
      const [priceA, priceB] = await Promise.all([
        fetchCgHistoricalPriceUsd(ev.tokenACgId, ev.timestamp),
        fetchCgHistoricalPriceUsd(ev.tokenBCgId, ev.timestamp),
      ]);
      return {
        ...ev,
        totalUsdValue: ev.tokenAAmount * priceA + ev.tokenBAmount * priceB,
        pricingSource: 'helius_rpc_plus_cg_history',
      };
    })
  );
}
```

- **UI & README contract:** Every LP row displays a pill badge (`CG Liquidity Events` in emerald, or `Helius RPC + CG History` in slate) with a tooltip explaining CoinGecko's Solana `/liquidity_events` scope (`meteora-damm-v2` and `pumpswap`, May 2026+).

### 4.2 Weekend Tokenized-Stock Downgrade (`src/lib/market-hours.ts`)

```ts
// 2026 NYSE market holidays (YYYY-MM-DD in America/New_York)
const NYSE_HOLIDAYS_2026 = new Set([
  '2026-01-01', '2026-01-19', '2026-02-16', '2026-04-03', '2026-05-25',
  '2026-06-19', '2026-07-03', '2026-09-07', '2026-11-26', '2026-12-25',
]);

export function isUsEquityMarketClosed(valuationDate: Date): boolean {
  const fmt = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/New_York',
    year: 'numeric', month: '2-digit', day: '2-digit',
    weekday: 'short', hour: '2-digit', minute: '2-digit', hour12: false,
  });
  const parts = Object.fromEntries(fmt.formatToParts(valuationDate).map(p => [p.type, p.value]));
  const isoDate = `${parts.year}-${parts.month}-${parts.day}`;

  if (parts.weekday === 'Sat' || parts.weekday === 'Sun' || NYSE_HOLIDAYS_2026.has(isoDate)) {
    return true;
  }
  const minutesEt = Number(parts.hour) * 60 + Number(parts.minute);
  return minutesEt < 9 * 60 + 30 || minutesEt >= 16 * 60; // Closed outside 09:30–16:00 ET
}
```

### 4.3 ASC 820 Classification & LARV Haircut Engine (`src/lib/valuation.ts`)

Deterministic classification order (user-configurable policy thresholds hashed into `policy_hash`):

1. **Spam / Dust Quarantine:** If `!whitelisted && spotUsd < 100 && usableDepthUsd < 5_000`, route to the isolated **Spam / Dust** tab (`larvUsd = 0`, excluded from main NAV).
2. **Locked / Vesting Override (UI Toggle):** If `markedLockedInUi === true` → **Level 3**, `note: "Contractually locked/vesting (ASU 2023-08 sale-restriction disclosure)"`, configurable illiquidity discount (default 30%–50% or marked separately as Restricted NAV).
3. **Illiquid Long-Tail Floor:** If `usableDepthUsd < 10_000` or no active price → **Level 3**, `larvUsd = spotUsd * 0.15` (or 0 if unpriced).
4. **Weekend / After-Hours Tokenized Equity Rule:** If `isTokenizedEquity` (matched against `data/tokenized-equities.json` or CoinGecko category) AND `isUsEquityMarketClosed(valuationDate)` → **Level 2**, `note: "Off-hours US equity downgrade (Level 1 -> Level 2; weekend/after-hours spread widening)"`, apply off-hours spread + pool-depth haircut.
5. **Thin Depth or Anomalous Print Rule:** If `anomalousTradeRatio > 0.05` OR `spotUsd / usableDepthUsd > 0.20` OR `spotUsd / cleanVol24hUsd > 0.10` → **Level 2**, compute depth-based LARV haircut:
   $$\text{haircut} = \min\!\left(0.95,\ \frac{\text{spotUsd}}{2 \times \text{effectiveDepthUsd}} + 0.5 \times \text{anomalousTradeRatio}\right)$$
   $$\text{larvUsd} = \text{spotUsd} \times (1 - \text{haircut})$$
6. **Active Principal Market:** Otherwise → **Level 1**, `larvUsd = spotUsd` (0% haircut).

### 4.4 Salted Merkle Tree & Mainnet Solana Memo Attestation (`src/lib/merkle.ts` & `src/lib/memo.ts`)

- **Canonical Leaf Format:** Each holding and LP basis summary is serialized with sorted keys, salted with a per-period 32-byte random hex nonce (`leafHash = sha256(nonce + ":" + canonicalJson)`), and combined into a binary SHA-256 Merkle tree.
- **Privacy Preservation:** Only the Merkle root and aggregate totals go onchain; the full `fairbook-audit-proof.json` (containing nonces + leaves + policy JSON) is downloaded locally by the CFO or shared privately with auditors.
- **Mainnet Solana Memo Payload (< 260 bytes, well inside the 566-byte limit):**

```ts
import { createMemoInstruction } from '@solana/spl-memo';
import { PublicKey, Transaction } from '@solana/web3.js';

export interface FairbookMemoCert {
  v: 1;
  app: 'fairbook';
  period_id: string;    // e.g. "2026-12-02T23:59Z"
  merkle_root: string;  // 64-char hex SHA-256 root
  spot_usd: number;     // integer USD cents or rounded dollars
  larv_usd: number;     // integer USD cents or rounded dollars
  policy_hash: string;  // 16-char hex SHA-256 of ASC 820 policy thresholds
}

export function buildFairbookMemoTx(signer: PublicKey, cert: FairbookMemoCert): Transaction {
  return new Transaction().add(
    createMemoInstruction(JSON.stringify(cert), [signer])
  );
}
```

- **Interactive 1-Byte Tamper Test (`/verify/[txSig]`):**
  1. Fetches the confirmed mainnet transaction via RPC, parses the `spl-memo` instruction data, and verifies the transaction's fee-payer/signer pubkey.
  2. Accepts drag-and-drop of `fairbook-audit-proof.json` (or auto-loads the demo proof).
  3. Recomputes the salted Merkle root in the browser via Web Crypto (`crypto.subtle.digest('SHA-256', ...)`).
  4. Displays **VERIFIED (Match)** in green, plus a **"Simulate 1-Byte Tamper"** button that increments one token's Spot USD by `$0.01` and immediately flips the banner to **TAMPER DETECTED (Merkle Root Mismatch)**—giving judges an unforgettable live proof in 5 seconds.

---

## 5. UI / UX Design (Analytics, Data & Media Track Polish)

1. **Landing Page (`/`): Public Solana DAO Spot-vs.-LARV Leaderboard**
   - Hero strip with a single input: *"Paste any Solana treasury or Squads multisig address"* + 1-click sample buttons.
   - Headline insight banner: *"Across 12 public Solana treasuries, $X.XM in headline Spot NAV shrinks to $Y.YM in Liquidity-Adjusted Realizable Value (Z% haircut)."*
   - Sortable table: **Treasury | Spot NAV | Realizable LARV | Haircut (%) | ASC 820 L1 / L2 / L3 Bar | Anomalous Flags | Open Audit**.
   - Secondary tab comparing DAO Realizable Ratios against **CoinGecko Public Treasuries** corporate benchmarks.
   - Shareable OG card / "Copy Insight Card" button for X/Twitter (directly hitting the Analytics track lens: *"is the insight original and accurate, and would people share it?"*).
2. **Treasury Workstation (`/treasury/[address]`)**
   - Top controls: **Valuation Timestamp Picker** (live or historical UTC period close, plus a quick *"Test Weekend Close"* button to showcase the tokenized-stock Level 1 → Level 2 downgrade live), **Cost-Basis Method** (FIFO / Weighted Average), and **Export Audit Pack (CSV / PDF / JSON Proof)**.
   - **Spot-vs.-LARV Waterfall Chart** visually decomposing the gap between headline Spot NAV and Realizable Value.
   - **ASC 820 Holdings Table** with Level 1/2/3 pills, `is_anomalous` badge, off-hours equity note, and the live **"Mark as Locked/Vesting (Level 3)"** switch.
   - **LP Cost-Basis Reconciler Tab** with explicit `CG Liquidity Events` vs. `Helius RPC + CG History` badges.
   - **Attest on Solana Mainnet** button signing the `spl-memo` tx and linking directly to Solscan + `/verify/[txSig]`.
3. **Public Auditor Verifier (`/verify/[txSig]`)**
   - Clean, auditor-friendly verification report showing Signer Pubkey, Block Time, Onchain Memo Root vs. Recomputed Proof Root, Policy Hash, and the 1-Byte Tamper simulator.

---

## 6. 13-Day Execution Plan (Dec 2 – Dec 15, 2026)

| Days | Dates | Milestone | Exit Criteria (Testable) |
|---|---|---|---|
| **Days 1–2** | Dec 2–3 | Repo setup, SQLite cache, CoinGecko Analyst proxy & Helius DAS scanner | `GET /api/treasury/[address]` returns live SPL + Token-2022 balances enriched with CoinGecko prices & pool depth with zero client-side key exposure. |
| **Days 3–4** | Dec 4–5 | `valuation.ts` (ASC 820, LARV, dust filter) + `market-hours.ts` (weekend equity downgrade) | All unit tests in `valuation.test.ts` pass, including Saturday/after-hours `TSLAx`/`SPYx` Level 1 → Level 2 downgrade and anomalous-trade haircut. |
| **Days 5–6** | Dec 6–7 | `lp-reconciler.ts` (DEX-gated `/liquidity_events` + Helius/CG-history fallback) | `lp-reconciler.test.ts` verifies zero HTTP 400s: `meteora-damm-v2` & `pumpswap` (`>= 2026-05-01`) hit `/liquidity_events`; Raydium/Orca/pre-May hit Helius + CG history. |
| **Days 7–8** | Dec 8–9 | Workstation UI (`/treasury/[address]`): Waterfall chart, ASC 820 table, Lock toggle, LP source badges | Interactive toggle updates LARV & Level 3 totals in <50ms; CSV & JSON proof exports download cleanly. |
| **Days 9–10** | Dec 10–11 | `merkle.ts`, `memo.ts`, Wallet Adapter, and `/verify/[txSig]` 1-byte tamper verifier | Real mainnet Solana Memo tx confirmed on Solscan; `/verify/[txSig]` passes clean proof and fails 1-byte tampered proof in browser. |
| **Days 11–12** | Dec 12–13 | Public Solana DAO Spot-vs.-LARV Leaderboard + CoinGecko Public Treasuries benchmark | 12–15 real Solana treasuries pre-cached in SQLite; landing page loads in <500ms with shareable stats. |
| **Day 13** | Dec 14–15 | QA, fresh-clone README verification, secret scan, 3-minute demo video & Superteam submission | Zero leaked keys (`git grep`), clean `npm install && npm run dev` from README, live URL + public GitHub repo + 3-min video submitted before 15 Dec deadline. |

---

## 7. Security, Compliance & Submission Checklist

- **API Key Hygiene:** `COINGECKO_API_KEY` and `HELIUS_API_KEY` live strictly in `.env.local` (gitignored). Add a pre-commit secret check so no key ever touches GitHub (explicit Long Tail disqualifier).
- **Zero Fund Custody:** Fairbook only requests a wallet signature for a read-only `spl-memo` transaction (~0.000005 SOL fee). It never requests SPL token approvals, delegate authority, or transfers.
- **Accounting Disclaimer:** All UI pages and CSV/PDF audit exports include a concise footer noting Fairbook is an audit-preparation and valuation-analytics tool, not a CPA firm or formal audit opinion.
- **Demo Video Script (<= 3 minutes):**
  1. `0:00–0:40` — Open on the **Public Solana DAO Spot-vs.-LARV Leaderboard** showing real headline-vs.-realizable haircuts across recognizable Solana DAOs.
  2. `0:40–1:30` — Click into a treasury: show the **LARV Waterfall**, toggle **"Test Weekend Close"** to watch a tokenized stock (`TSLAx`/`SPYx`) auto-downgrade from **Level 1 → Level 2**, flip **"Mark as Locked/Vesting (Level 3)"**, and show the **DEX-Gated LP Cost-Basis** source badges (`CG Liquidity Events` vs. `Helius RPC + CG History`).
  3. `1:30–2:30` — Click **Attest on Solana Mainnet** (Phantom signs the `spl-memo` tx), open the live Solscan tx, jump to `/verify/[txSig]`, verify the exported proof, and click **Simulate 1-Byte Tamper** to show instant cryptographic rejection.
  4. `2:30–3:00` — Close with CoinGecko Analyst REST architecture & P2 roadmap (Webhooks, Anchor PDA, Streamflow SDK, x402).
