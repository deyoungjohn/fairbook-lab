# Fairbook Lab — Agent Hard Rules (`AGENTS.md`)

All agents (cloud or local) working on Fairbook MUST read this file before taking any action. These are hard rules with zero exceptions; violations result in PR rejection.

---

## 1. Core Governance Rules (Per `Order.md`)

1. **`fairbook` `main` Is Orchestrator-Only (Rule 1):**
   - ONLY the Orchestrator may push to or merge into `main` on `deyoungjohn/fairbook`.
   - Every build agent MUST create a descriptive feature branch off `main` (e.g., `feat/phase-1-foundation`, `feat/phase-2-valuation-engine`).
   - NEVER force-push, rewrite history on `main`, or merge your own PR on `fairbook`.
2. **Governance Files Are Orchestrator-Only:**
   - Build agents MUST NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
3. **Repository Split (`fairbook-lab` vs `fairbook`):**
   - **Code Repo (Public):** `https://github.com/deyoungjohn/fairbook` (local: `fairbook-lab/fairbook/`)
   - **Lab Repo (Docs/Ops):** `https://github.com/deyoungjohn/fairbook-lab` (local: `fairbook-lab/`)
   - Local agents MAY push doc/handoff updates directly to `fairbook-lab` `main` (always `git pull --rebase origin main` first). Cloud agents without push access export a git bundle per the Cloud Agent Bundle Handoff Protocol in their prompt.
   - NEVER commit application source code, `node_modules/`, build artifacts, `.worktrees/`, `.bundles/`, or the nested `fairbook/` directory into `fairbook-lab`.
4. **Zero Secrets (DISQUALIFIER GUARDRAIL):**
   - NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, wallet private keys, seed phrases, or `.env.local` to either repo.
   - Every new environment variable MUST be added to `.env.example` with a placeholder value.
   - All CoinGecko (`x-cg-pro-api-key`) and Helius API calls MUST run strictly server-side (`src/app/api/*`, `src/lib/*`). NEVER expose API keys via `NEXT_PUBLIC_*` or client components.
   - Before handoff/push, run a secret scan (e.g., `git diff origin/main | grep -iE "CG-|api_key|secret|private_key"`) and verify `.env.local` is gitignored.
   - **Zero Fund Custody:** Fairbook only requests wallet signatures for read-only `spl-memo` transactions (~0.000005 SOL fee). NEVER add code that requests SPL token approvals, delegate authority, or fund transfers.
5. **Mandatory Read-Before-Work:**
   - Before writing code, pull latest `main` on both repos and read `AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `fairbook_engineering_blueprint.md`, and your assigned file in `prompts/`.
6. **Mandatory Update-After-Work:**
   - Before finishing, update `MEMORY.md`, log every bug/quirk/wrong assumption in `FRICTION_LOG.md`, and write `handoffs/<agent>-phase-<N>.md`.
7. **Verify Before Handoff:**
   - Run install, typecheck (`npx tsc --noEmit`), tests (`npm test`), lint (if configured), and build (`npm run build`) in `fairbook` — all MUST pass with zero errors. Report exact commands and outputs in your handoff.
8. **Strict Scope Discipline:**
   - Implement ONLY what is specified in your assigned phase prompt. Log out-of-scope discoveries in `FRICTION_LOG.md` instead of silently rewriting unrelated modules.

---

## 2. Blueprint Scope Lock Guardrails (P1)

Follow [`fairbook_engineering_blueprint.md`](./fairbook_engineering_blueprint.md) strictly. Do NOT introduce P2 features into P1:
- **Strict DEX/Date Gate for `/liquidity_events`:** Call CoinGecko `/onchain/networks/solana/pools/{pool}/liquidity_events` ONLY when `dex_id` is `meteora-damm-v2` or `pumpswap` AND `timestamp >= 2026-05-01T00:00:00Z`. All Raydium, Orca, Meteora DLMM v1, and pre-May 2026 LP positions MUST fall back to Helius Enhanced Transactions / Solana RPC + CoinGecko historical pricing (`/coins/{id}/market_chart/range` or `/coins/{id}/history`).
- **Zero Webhooks in P1:** All workflows run on-demand via CoinGecko Analyst REST endpoints with SQLite caching (`better-sqlite3`).
- **Zero Anchor / Rust in P1:** Onchain attestation uses `@solana/spl-memo` directly on mainnet.
- **Zero Streamflow SDK / x402 in P1:** Lockups use the UI `"Mark as Locked/Vesting (Level 3)"` toggle.
- **Off-Hours Tokenized Equity Rule:** Tokenized US equities (`TSLAx`, `SPYx`, etc.) MUST downgrade from ASC 820 Level 1 -> Level 2 outside 09:30–16:00 ET, on weekends, and on 2026 NYSE holidays.
