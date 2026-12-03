# Fairbook — Orchestrator Operating Rules & Decision Log (`ORCHESTRATOR.md`)

> **Orchestrator-Only File:** Build agents MUST NOT edit this file.

---

## Mandatory Orchestrator Standing Rules (Per `Order.md`)

1. **Always Write the Next Prompt Automatically:** Immediately upon merging a phase PR, author the next phase prompt in `prompts/` (`prompts/agent-<X>-phase-<N>.md`) and push to `fairbook-lab` `main` without waiting to be asked.
2. **Always Provide a Copy-Paste Nudge:** Right after writing any agent prompt, output a short, copy-pasteable nudge block in chat so the user can dispatch the agent in one paste.
3. **Move (Never Copy) Handoff Bundles:** When cloud agents cannot push to GitHub, the user downloads the handoff zip to Windows Downloads (`/mnt/c/Users/<USER>/Downloads`) and nudges the Orchestrator. Always **`mv`** (never `cp`) the zip into `fairbook-lab/.bundles/phase-<N>/` so the Downloads folder never gets cluttered.
4. **Dedicated Git Worktree Per Agent/Phase:** Never apply an agent's bundle directly onto your main working tree. Fetch the bundle into a feature branch and check it out in a dedicated worktree (`fairbook-lab/.worktrees/<agent>-phase-<N>`), review and verify everything there, then push, open a real GitHub PR, and merge to `main`.

---

## Current Build State

- **Active Phase:** Phase 7 — QA, README Polish, Secret Guard & Submission Readiness
- **Assigned Agent:** Cloud Agent 1 (`prompts/agent-1-phase-7.md` — sole active cloud agent until further notice)
- **`fairbook` `main` HEAD:** `0cd543d` (`Merge pull request #6 from deyoungjohn/feat/phase-6-leaderboard`)
- **Merged PRs:**
  - PR #1 (`https://github.com/deyoungjohn/fairbook/pull/1`) — Phase 1 Foundation (`c09d0e5`, 10/10 tests)
  - PR #2 (`https://github.com/deyoungjohn/fairbook/pull/2`) — Phase 2 Valuation Engine & Market Hours (`b13286e`, 23/23 tests)
  - PR #3 (`https://github.com/deyoungjohn/fairbook/pull/3`) — Phase 3 DEX-Gated LP Cost-Basis Reconciler (`dadcc45`, 31/31 tests)
  - PR #4 (`https://github.com/deyoungjohn/fairbook/pull/4`) — Phase 4 Treasury Workstation UI & Audit Pack Export (`ba6834d`, 35/35 tests)
  - PR #5 (`https://github.com/deyoungjohn/fairbook/pull/5`) — Phase 5 Salted Merkle Tree, Mainnet Memo & Verifier (`fd9f5fe`, 44/44 tests)
  - PR #6 (`https://github.com/deyoungjohn/fairbook/pull/6`) — Phase 6 Public DAO Leaderboard & Corporate Benchmark (`0cd543d`, 48/48 tests)

---

## Decision Log

### DEC-001 — Dual-Repository Structure (`fairbook-lab` vs `fairbook`)
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Keep internal coordination docs (`AGENTS.md`, `ORCHESTRATOR.md`, `BUILD_PLAN.md`, `MEMORY.md`, `FRICTION_LOG.md`, `Order.md`, `prompts/`, `handoffs/`, `fairbook_engineering_blueprint.md`) in `deyoungjohn/fairbook-lab`, and keep all production application code strictly in `deyoungjohn/fairbook`. Locally, `fairbook/`, `.worktrees/`, and `.bundles/` are gitignored in `fairbook-lab/.gitignore`.
- **Rationale:** Keeps the public hackathon submission repo (`fairbook`) clean and auditor-friendly while allowing structured multi-agent coordination in `fairbook-lab`.

### DEC-002 — Branch Protection & Merge Model
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Both repos use `main` as their default branch (`master` deleted). On `fairbook`, ONLY the Orchestrator pushes/merges to `main`; all worker agents work on feature branches and submit via PR (or bundle handoff reviewed in a dedicated worktree and PR-merged by the Orchestrator).
- **Rationale:** Prevents conflicting code pushes and ensures every phase passes Orchestrator review, secret scanning, and scope checks before landing on `fairbook/main`.

### DEC-003 — Stack & Testing Harness Lock-In
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Next.js 15 (App Router, TypeScript, Tailwind CSS), `better-sqlite3` for SQLite caching (`cg_cache` + `leaderboard_snapshots`), Vitest (`vitest`) for unit tests, and `@solana/web3.js` + `@solana/spl-memo` + `@solana/wallet-adapter-react`.
- **Rationale:** Matches the blueprint's zero-Rust single-repo architecture and provides fast deterministic test execution in both local and cloud environments without requiring live API keys for unit tests.

### DEC-004 — Phase 1 Delegation to Cloud Agent 1
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 1 (Next.js 15 scaffold, SQLite cache, CoinGecko Analyst server-only proxy, Helius DAS scanner, static registries, and `GET /api/treasury/[address]` base enrichment route) to Cloud Agent 1 via `prompts/agent-1-phase-1.md`.
- **Rationale:** Establishes the typed foundation and caching layer early, unblocking subsequent phases cleanly.

### DEC-005 — Adopt `Order.md` Multi-Agent Orchestration Playbook
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Adopt [`Order.md`](./Order.md) as the binding orchestration workflow for Fairbook: 4 Orchestrator Standing Rules, Cloud Agent Bundle Handoff Protocol (`.bundles/phase-<N>/`), dedicated git worktree review (`.worktrees/<agent>-phase-<N>`), standardized `DEC-XXX` / `FL-XXX` / `MEMORY.md` templates, and prompt naming `prompts/agent-<X>-phase-<N>.md`.
- **Rationale:** Battle-tested multi-agent workflow (0 merge conflicts, 0 leaked secrets) that supports cloud agents seamlessly even when they cannot push directly to GitHub.

### DEC-006 — Phase 2 Delegation to Cloud Agent 2
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 2 (`src/lib/market-hours.ts`, `src/lib/valuation.ts`, `?at=`/`?locked=` wiring in `GET /api/treasury/[address]`, and `tests/valuation.test.ts`) to Cloud Agent 2 via `prompts/agent-2-phase-2.md`, branched off `c09d0e5`.
- **Rationale:** Builds directly on Phase 1's `EnrichedHolding` contract and `ValuationPolicy`/`ValuedHolding` types while producing deterministic waterfall and `policyHash` outputs needed by Phases 4, 5, and 6.

### DEC-007 — Single Active Cloud Agent (Agent 1) & Phase 3 Delegation
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Cloud Agent 1 is the sole active cloud build agent until the user indicates another agent is available. Assign Phase 3 (`src/lib/lp-reconciler.ts`, full `parseHeliusLpTransactions` in `src/lib/helius.ts`, `GET /api/lp-basis`, and `tests/lp-reconciler.test.ts`) to Cloud Agent 1 via `prompts/agent-1-phase-3.md`, branched off `b13286e`.
- **Rationale:** Keeps prompt/handoff/bundle naming consistent with the active agent roster (`agent-1-phase-3`) and maintains sequential momentum on `fairbook` `main`.

### DEC-008 — Phase 4 Workstation UI & Export Delegation to Agent 1
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 4 (`src/lib/export.ts`, `LarvWaterfallChart`, `HoldingsAsc820Table`, `LpCostBasisTable`, `/treasury/[address]` workstation, and `tests/export.test.ts`) to Cloud Agent 1 via `prompts/agent-1-phase-4.md`, branched off `dadcc45`. Use pure responsive SVG/Tailwind for the waterfall chart (zero heavy charting dependency bloat) and include a Demo Treasury Snapshot fallback when server API keys are not set.
- **Rationale:** Keeps bundle size small, avoids Node 18/React 19 peer dependency conflicts, delivers <50ms client-side recomputation using `src/lib/valuation.ts`, and makes the workstation immediately demoable offline or with live keys.

### DEC-009 — Phase 5 Merkle, Mainnet Memo & Verifier Delegation (React 19 Wallet Adapter Hygiene)
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 5 (`src/lib/merkle.ts`, `src/lib/memo.ts`, `WalletProvider.tsx`, `AttestMemoButton.tsx`, `GET /api/verify/[txSig]`, `/verify/[txSig]`, and `tests/merkle.test.ts`) to Cloud Agent 1 via `prompts/agent-1-phase-5.md`, branched off `ba6834d`. Build `WalletProvider.tsx` using direct Phantom / Solflare / Backpack browser providers + `@solana/web3.js` (and Memo Program `MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr` directly or via `@solana/spl-memo`) rather than pulling React 18 `@solana/wallet-adapter-react-ui` packages that conflict with React 19.
- **Rationale:** Guarantees zero React 19 peer-dependency errors, zero extra bundle bloat, preserves hardlinked `node_modules` speed, and supports real Phantom/Solflare/Backpack mainnet `spl-memo` signing plus offline demo verification.

### DEC-010 — Phase 6 Public Leaderboard & Corporate Benchmark Delegation to Agent 1
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 6 (`src/lib/leaderboard.ts`, `GET /api/leaderboard`, `scripts/refresh-leaderboard.ts`, `src/components/LeaderboardTable.tsx`, `/` landing page, and `tests/leaderboard.test.ts`) to Cloud Agent 1 via `prompts/agent-1-phase-6.md`, branched off `fd9f5fe`. Render `/` server-side from SQLite `leaderboard_snapshots` with a deterministic 12-DAO seeded fallback so initial load is <500ms even without live API keys.
- **Rationale:** Directly serves the Analytics, Data & Media judging criteria (original, accurate, shareable insight on first paint) while staying within CoinGecko Analyst credit discipline.

### DEC-011 — Phase 7 QA, README Polish & Secret-Guard Delegation to Agent 1
- **Date:** 2026-12-03
- **Status:** ACTIVE
- **Decision:** Assign Phase 7 (`README.md` judge-ready documentation with CoinGecko endpoint map, DEX coverage note, verification guide, P2 roadmap, `scripts/secret-scan.mjs` + `npm run check:secrets`, and end-to-end QA smoke tests) to Cloud Agent 1 via `prompts/agent-1-phase-7.md` on `chore/phase-7-qa-submission` off `0cd543d`.
- **Rationale:** Completes every submission-checklist item in the blueprint (`§6` Day 13 & `§7`) cleanly in PR #7 before the Orchestrator runs final fresh-clone/deployment checks and demo recording.
