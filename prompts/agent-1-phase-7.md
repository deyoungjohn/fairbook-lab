# Cloud Agent 1 — Phase 7: QA, Judge-Ready README, Secret Guard & Submission Polish

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

All 6 feature phases are merged into `deyoungjohn/fairbook` `main` (`0cd543d`, 48/48 tests passing). Phase 7 finishes the submission-readiness polish required by `fairbook_engineering_blueprint.md` §6 & §7.

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `0cd543d`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-001`–`DEC-011`)
3. `MEMORY.md` — Complete Phase 1–6 summary
4. `FRICTION_LOG.md` — Known pitfalls (`FL-001`–`FL-007`)
5. `fairbook_engineering_blueprint.md` — Especially §1, §3, §6 (Day 13), and §7 (Security, Compliance & Submission Checklist)

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `chore/phase-7-qa-submission` branched off `main` (`0cd543d`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets:** NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, private keys, or `.env.local`.
- **Zero New Dependencies:** Keep `package-lock.json` unchanged.

---

## 3. Phase 7 Deliverables (in `deyoungjohn/fairbook`, branch `chore/phase-7-qa-submission`)

### 3.1 Judge-Ready `README.md`
Replace the minimal Phase 0 `README.md` with a crisp, comprehensive, judge-ready guide covering every blueprint requirement:
1. **Overview & Value Proposition:** FASB ASU 2023-08 / ASC 820 fair-value classification, Alameda-proof Liquidity-Adjusted Realizable Value (LARV), DEX-gated LP cost-basis reconciliation, and mainnet Solana Memo Merkle-anchored NAV certificates.
2. **Quickstart (Fresh Clone):**
   - Exact commands (`git clone`, `cp .env.example .env.local`, `npm install`, `npm run dev`, `npm test`, `npm run build`, `npm run check:secrets`).
   - Note Node 20+ recommended (and `npm rebuild better-sqlite3` note for Node 18 if native bindings need rebuilding).
   - Explain both **Live Mode** (with `COINGECKO_API_KEY` + `HELIUS_API_KEY` + `npx tsx scripts/refresh-leaderboard.ts`) and **Zero-Key Demo Mode** (works immediately out-of-the-box on `/`, `/treasury/[address]`, and `/verify/demo`).
3. **CoinGecko Analyst API Endpoint Map & Caching Discipline Table:**
   - Document every endpoint used (`/onchain/networks/solana/tokens/multi/{addresses}`, `/coins/markets`, `/onchain/networks/solana/tokens/{address}/pools`, `/onchain/networks/solana/pools/{pool}/trades?include_anomalous=true`, `/onchain/networks/solana/pools/{pool}/liquidity_events`, `/coins/{id}/market_chart/range`, `/companies/public_treasury/{coin_id}`), its SQLite TTL (`600s`, `900s`, `0` immutable, `21600s`), and strict server-side proxy enforcement.
4. **Solana DEX Coverage Note (`FL-001`):**
   - Explicitly explain why `/liquidity_events` is strictly gated to `meteora-damm-v2` and `pumpswap` (`>= 2026-05-01T00:00:00Z`) and how Raydium, Orca, Meteora DLMM v1, and pre-May 2026 pools automatically route through Helius Enhanced Transactions + permanently cached CoinGecko historical pricing (`Helius RPC + CG History` badge) with zero HTTP 400 errors.
5. **ASC 820 & LARV Methodology + Off-Hours Tokenized Equity Rule:**
   - Concise summary of the 6-step deterministic classification order, LARV haircut formula, 2026 NYSE holiday & 09:30–16:00 ET market-hours downgrade (`TSLAx`, `SPYx`, etc. Level 1 -> Level 2), and `"Mark as Locked/Vesting (Level 3)"` toggle.
6. **Mainnet Solana Memo Attestation & 1-Byte Tamper Verification Guide:**
   - How salted SHA-256 Merkle proofs preserve holding privacy while anchoring `<260`-byte certs via read-only `spl-memo` (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`, zero fund custody / zero token approvals).
   - Step-by-step instructions to verify a proof on `/verify/[txSig]` or test `/verify/demo` with **Simulate 1-Byte Tamper (+$0.01)**.
7. **Security, Zero Fund Custody & Accounting Disclaimer + P2 Roadmap:**
   - API key hygiene, zero fund custody statement, accounting disclaimer, and concise P2 roadmap (CoinGecko Webhooks, Anchor `NavRegistry` PDA, Streamflow SDK lockups, x402 verification API).

### 3.2 Secret-Scan Guard Script (`scripts/secret-scan.mjs` + `package.json`)
- Add a lightweight zero-dependency Node ESM script `scripts/secret-scan.mjs` that scans tracked git files (`git ls-files`) for:
  - `.env.local` or `.env` (excluding `.env.example`)
  - Real CoinGecko keys (`CG-[A-Za-z0-9]{16,}`)
  - Hardcoded Helius API keys in URLs (`api-key=[A-Za-z0-9-]{16,}`)
  - Private key PEM headers (`-----BEGIN.*PRIVATE KEY-----`) or hardcoded Solana 64-byte keypair arrays
  - Any `NEXT_PUBLIC_COINGECKO` or `NEXT_PUBLIC_HELIUS` references
- Exits `0` with `OK: zero secrets detected` or `1` with offending file/line.
- Add `"check:secrets": "node scripts/secret-scan.mjs"` to `package.json` scripts.

### 3.3 End-to-End Smoke Test (`tests/e2e-smoke.test.ts`)
Write a clean offline integration smoke test verifying the full user journey end-to-end:
1. `GET /api/leaderboard` returns `200` with 12 DAOs, aggregate Spot > LARV, and corporate benchmarks.
2. Demo treasury holdings (`DEMO_HOLDINGS`) valued at weekday open vs. Saturday weekend close verify `TSLAx`/`SPYx` Level 1 -> Level 2 downgrade, lock toggle -> Level 3, and waterfall conservation.
3. `buildAuditProofPackage` -> `createFairbookMemoCert` (< 260 bytes) -> `buildFairbookMemoTx` (read-only `MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`) -> `verifySaltedMerkleProof` passes clean and fails on `+$0.01` 1-byte tamper.
4. `GET /api/verify/demo` returns `200` with a cert matching the demo proof package.
5. `generateGaapCsv` & `generatePrintableAuditHtml` both include `ACCOUNTING_DISCLAIMER`.

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `chore/phase-7-qa-submission`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (ALL 7 test files)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run check:secrets` passes (`exit 0`)
   - `npm run build` passes with 0 errors
2. In `fairbook-lab` (on `main`):
   - Append your Phase 7 entry to `MEMORY.md`
   - Log any bugs/quirks in `FRICTION_LOG.md` (if any)
   - Write `handoffs/agent-1-phase-7.md` with exact verification commands/outputs and final submission readiness notes.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `chore/phase-7-qa-submission` (branched off latest `main` `0cd543d`).
   - Export bundle: `git bundle create fairbook-phase-7.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-7.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-1-phase-7.bundle origin/main..HEAD`
3. Package `fairbook-phase-7.bundle`, `fairbook-lab-agent-1-phase-7.bundle`, and `agent-1-phase-7-handoff.md` into `fairbook-phase-7-handoff.zip`.
