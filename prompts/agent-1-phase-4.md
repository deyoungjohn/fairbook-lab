# Cloud Agent 1 — Phase 4: Treasury Workstation UI & Audit Pack Export

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `dadcc45`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-001`–`DEC-008`)
3. `BUILD_PLAN.md` — Phased roadmap
4. `MEMORY.md` — Current state and Phase 1–3 exported contracts
5. `FRICTION_LOG.md` — Known pitfalls and API guardrails (`FL-XXX`)
6. `fairbook_engineering_blueprint.md` — Full P1 technical specification (especially §5.2 Workstation UI & §7 Accounting Disclaimer)
7. `handoffs/agent-1-phase-3.md` — Phase 3 handoff notes

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `feat/phase-4-workstation-ui` branched off `main` (`dadcc45`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, or `.env.local`. Client components MUST ONLY call Fairbook's own `/api/*` routes — NEVER call CoinGecko or Helius directly from the browser.
- **Strict Scope Lock:** Implement ONLY Phase 4 deliverables below (no Phase 5 Solana Wallet Adapter / Merkle / Memo / `/verify/[txSig]`, no Phase 6 full `/` Leaderboard yet). Keep all 31 existing tests passing!
- **Dependency Discipline (`DEC-008`):** Do NOT add heavy charting or headless PDF packages. Build `LarvWaterfallChart` with crisp, responsive SVG + Tailwind CSS so `package-lock.json` stays clean and fast.

---

## 3. Phase 4 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-4-workstation-ui`)

### 3.1 GAAP/IFRS Audit Pack Export Utilities (`src/lib/export.ts`)
Pure, browser-safe module exporting:
1. `ACCOUNTING_DISCLAIMER`:
   `"Fairbook is an audit-preparation and valuation-analytics tool, not a CPA firm or formal audit opinion."`
2. `generateGaapCsv(report: TreasuryApiResponse, lpSummaries?: LpCostBasisSummary[]): string`
   - Properly RFC-4180 escapes fields containing commas, quotes, or newlines.
   - Includes a concise metadata header block (`Treasury Address`, `Valuation Timestamp (UTC)`, `Policy Hash`, `Gross Spot NAV (USD)`, `Non-Quarantined Spot NAV (USD)`, `Realizable LARV (USD)`, `Total Haircut (%)`, `Realizable Ratio (%)`, `ASC 820 Level 1 / Level 2 / Level 3`).
   - Includes all `valuedHoldings` and `quarantinedDust` rows with columns: `Mint`, `Symbol`, `Name`, `Token Program`, `Tokenized Equity`, `Quantity`, `Price (USD)`, `Spot NAV (USD)`, `Usable Depth (USD)`, `Anomalous Ratio (%)`, `ASC 820 Level`, `Haircut (%)`, `Realizable LARV (USD)`, `Locked/Vesting`, `Quarantined Dust`, `Classification Note`.
   - If `lpSummaries` are provided, appends an LP Cost-Basis section (`Method`, `Pricing Source`, `Total Added (USD)`, `Total Removed (USD)`, `Remaining Cost Basis (USD)`, `Realized PnL (USD)`, `Unrealized PnL (USD)`).
   - Always appends the `ACCOUNTING_DISCLAIMER` footer row.
3. `generateAuditProofJson(report: TreasuryApiResponse, lpSummaries?: LpCostBasisSummary[]): string`
   - Pretty-printed JSON containing `schemaVersion: 1`, `app: 'fairbook'`, `address`, `fetchedAt`, `valuationTimestamp`, `policyHash`, `policy`, `summary`, `valuedHoldings`, `quarantinedDust`, `lpSummaries`, and `disclaimer`. (Structured so Phase 5's `merkle.ts` can extend it cleanly with nonces & Merkle root.)
4. `generatePrintableAuditHtml(report: TreasuryApiResponse, lpSummaries?: LpCostBasisSummary[]): string`
   - Clean, self-contained HTML document with `@media print` styling for browser Print / Save as PDF, displaying KPIs, ASC 820 table, LARV waterfall summary, LP basis summary (if present), and the `ACCOUNTING_DISCLAIMER` footer (properly HTML-escaped to prevent XSS).
5. `downloadFile(content: string, filename: string, mimeType: string): void` and `openPrintableAuditReport(html: string): void` browser helpers.

### 3.2 Spot-vs.-LARV Waterfall Chart (`src/components/LarvWaterfallChart.tsx`)
- `'use client'` component taking `waterfall: LarvWaterfallBreakdown` (from `src/lib/types.ts`).
- Visually decomposes the bridge from **Gross Spot NAV** -> **Dust/Spam Quarantine** -> **Anomalous Prints** -> **Thin Depth** -> **Off-Hours Equity** -> **Locked/Vesting** -> **Illiquid Floor** -> **Final Realizable LARV**.
- Responsive SVG / Tailwind bar chart with institutional dark styling (`#0b0f17` / `#111827`, emerald for Spot & Final LARV, rose/amber for haircut steps), formatted USD labels (`$1.24M`, `-$84.2K`), percentage of Gross Spot, and clean hover/title tooltips.
- Zero-deduction steps remain legible or compactly labeled so the bridge is always crystal clear.

### 3.3 ASC 820 Holdings Table (`src/components/HoldingsAsc820Table.tsx`)
- `'use client'` component displaying:
  - Tab switcher: **Active Holdings (`valuedHoldings.length`)** and **Quarantined Spam / Dust (`quarantinedDust.length`)**.
  - Columns: Asset (`symbol`, `name`, `SPL` / `Token-2022` chip, `Tokenized Equity` indigo badge when `isTokenizedEquity`), Quantity, Spot NAV, Pool Depth, ASC 820 Level pill (`Level 1` emerald, `Level 2` amber, `Level 3` rose), Risk Flags (`Anomalous` rose badge when `isAnomalous`, `Off-Hours` amber badge when downgraded off-hours), Haircut %, Realizable LARV, and **"Mark as Locked/Vesting (Level 3)"** interactive toggle switch!
  - Displays each holding's `classificationNote` inline or as a clean subtitle row (so judges immediately see `"Off-hours US equity downgrade (Level 1 -> Level 2; weekend/after-hours spread widening)"` and `"Contractually locked/vesting (ASU 2023-08 sale-restriction disclosure)"`).
  - Uses `tabular-nums` for all numeric columns.

### 3.4 LP Cost-Basis Reconciler Tab (`src/components/LpCostBasisTable.tsx`)
- `'use client'` component displaying:
  - **Cost-Basis Method** switcher (`FIFO` / `Weighted Average`) synced with parent workstation controls.
  - Explicit source badge pill on every summary and event row:
    - **`CG Liquidity Events`** in **emerald** (`pricingSource === 'coingecko_liquidity_events'`)
    - **`Helius RPC + CG History`** in **slate** (`pricingSource === 'helius_rpc_plus_cg_history'`)
    - Each badge includes a hover/title tooltip explaining CoinGecko's Solana `/liquidity_events` scope (`meteora-damm-v2` and `pumpswap`, May 2026+ only; Raydium, Orca, Meteora DLMM v1, and pre-May 2026 fall back to Helius RPC + CoinGecko historical pricing).
  - KPI strip for the active LP position (`Total Added`, `Total Removed`, `Remaining Cost Basis`, `Realized PnL`, `Unrealized PnL`) + chronological event table (`Timestamp`, `Kind`, `Token A`, `Token B`, `USD Value`, `Source Badge`, `Tx Hash` linking to Solscan).
  - Interactive **"Reconcile LP Position"** form (`poolAddress`, `dexId` select with `meteora-damm-v2` / `pumpswap` / `raydium` / `orca` / `meteora-dlmm-v1`, `firstDepositTs`, `currentValueUsd`) that calls `GET /api/lp-basis`, PLUS 2-click demo LP positions (one post-May 2026 `meteora-damm-v2` showing emerald `CG Liquidity Events` and one `raydium` showing slate `Helius RPC + CG History`) so the DEX gate is immediately demonstrable!

### 3.5 Treasury Workstation Page (`/treasury/[address]`) & Demo Fallback
- Create `src/lib/demo-treasury.ts` containing a realistic, deterministic `EnrichedHolding[]` + sample LP positions fixture (including `SOL`, `USDC`, `mSOL`, `TSLAx` tokenized equity, `SPYx` tokenized equity, a thin-depth governance token, an anomalous-volume meme token, an illiquid long-tail token, and a quarantined spam/dust token).
- Create `src/components/TreasuryWorkstation.tsx` (`'use client'`) and `src/app/treasury/[address]/page.tsx`:
  - Fetches `GET /api/treasury/[address]` on load. If the API returns `503` (missing server API keys in local dev) or user clicks **"Load Demo Snapshot"**, loads the deterministic demo holdings for that address with a clear `"Demo Snapshot Mode"` banner so every interactive control works offline!
  - **Live `<50ms` client-side recomputation:** Calls `valueTreasuryHoldings(rawEnrichedHoldings, { valuationDate, lockedMints })` directly in the browser (using `useMemo`) whenever the user:
    - flips any holding's **"Mark as Locked/Vesting (Level 3)"** switch,
    - changes the **Valuation Timestamp Picker**, or
    - clicks the **"Test Weekend Close"** button (toggles between Saturday `2026-06-13T16:00:00Z` to trigger the `TSLAx`/`SPYx` Level 1 -> Level 2 downgrade live, and Weekday NYSE Open `2026-06-10T15:00:00Z`!).
  - Displays top KPI strip: **Gross Spot NAV**, **Realizable LARV**, **Total Haircut (%)**, **Realizable Ratio**, **ASC 820 L1 / L2 / L3 Distribution Bar**, **US Equity Market Status Pill** (`NYSE Open` / `NYSE Closed: Weekend` / `NYSE Closed: After-Hours` / `NYSE Holiday`), and **Policy Hash** (`policyHash`).
  - Top action bar: **Export CSV**, **Print / PDF**, **Export JSON Proof**, and a clean placeholder button **"Attest on Solana Mainnet (Phase 5)"** (disabled with tooltip noting Phase 5 Solana Memo attestation).
  - Main workspace tabs or sections: **Overview & LARV Waterfall + ASC 820 Holdings Table** and **LP Cost-Basis Reconciler**.
- Update `src/app/layout.tsx`:
  - Remove the `"Phase 1 Foundation"` badge.
  - Wire top navigation links (`Leaderboard` -> `/`, `Workstation` -> `/treasury/Du3Ysj1wKbxPKkuPPnvzQLQh8oMSVifs3jGZjJWXFmHN`, `Verifier` -> `/verify/demo` or muted Phase 5 label).

### 3.6 Unit Tests (`tests/export.test.ts`)
Write offline Vitest unit tests covering:
- `generateGaapCsv`: verifies RFC-4180 quoting/escaping, required header KPIs, active + quarantined dust rows, locked holding row, optional LP summary section, and `ACCOUNTING_DISCLAIMER` footer.
- `generateAuditProofJson`: verifies valid JSON output, `policyHash`, `valuation`, `valuedHoldings`, `quarantinedDust`, and `disclaimer`.
- `generatePrintableAuditHtml`: verifies HTML escaping of special characters, presence of address, `policyHash`, KPI totals, and `ACCOUNTING_DISCLAIMER`.
- `demo-treasury.ts` + `valueTreasuryHoldings`: verifies toggling from weekday open (`2026-06-10T15:00:00Z`) to Saturday (`2026-06-13T16:00:00Z`) downgrades `TSLAx`/`SPYx` from Level 1 -> Level 2 and increases `offHoursDowngradeCount`.

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `feat/phase-4-workstation-ui`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (ALL 4 test files: `cache-and-proxy.test.ts`, `valuation.test.ts`, `lp-reconciler.test.ts`, `export.test.ts`)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run build` passes with 0 errors (routes `/`, `/treasury/[address]`, `/api/treasury/[address]`, `/api/lp-basis` all build cleanly)
   - Secret scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`) confirms zero leaked secrets
2. In `fairbook-lab` (on `main`):
   - Append your Phase 4 entry to `MEMORY.md`
   - Log any bugs/quirks/wrong assumptions in `FRICTION_LOG.md` (`FL-XXX` format)
   - Write `handoffs/agent-1-phase-4.md` with exact verification commands/outputs, files changed, exported contracts, and notes for Phase 5.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `feat/phase-4-workstation-ui` (branched off latest `main` `dadcc45`).
   - Export bundle: `git bundle create fairbook-phase-4.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-4.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-1-phase-4.bundle origin/main..HEAD`
3. Package `fairbook-phase-4.bundle`, `fairbook-lab-agent-1-phase-4.bundle`, and `agent-1-phase-4-handoff.md` into `fairbook-phase-4-handoff.zip`.
