# Cloud Agent 1 — Phase 5: Salted Merkle Tree, Mainnet Solana Memo & Verifier

You are **Agent 1**, a cloud engineering agent working on **Fairbook** (a Solana DAO & digital-asset treasury fair-value & LARV analytics platform for the Long Tail: CoinGecko API Hackathon on Solana).

---

## 1. Mandatory Reading (Read First!)

Clone or pull both repositories:
- **Lab Repo (Docs/Memory/Handoffs):** `https://github.com/deyoungjohn/fairbook-lab` (branch: `main`)
- **Code Repo (Public App):** `https://github.com/deyoungjohn/fairbook` (branch: `main`, base SHA: `ba6834d`)

Before writing any code, read these files in `fairbook-lab`:
1. `AGENTS.md` — **Hard rules (MUST follow without exception)**
2. `ORCHESTRATOR.md` — Architectural & stack decisions (`DEC-001`–`DEC-009`)
3. `BUILD_PLAN.md` — Phased roadmap
4. `MEMORY.md` — Current state and Phase 1–4 exported contracts
5. `FRICTION_LOG.md` — Known pitfalls and API guardrails (`FL-XXX`)
6. `fairbook_engineering_blueprint.md` — Full P1 technical specification (especially §4.4 & §5.3)
7. `handoffs/agent-1-phase-4.md` — Phase 4 handoff notes

---

## 2. Hard Rules Reminder

- **Rule 1 (CRITICAL):** NEVER push directly to `main` on `deyoungjohn/fairbook`. Work on branch `feat/phase-5-merkle-memo-verify` branched off `main` (`ba6834d`).
- **Governance Files Are Orchestrator-Only:** NEVER edit `AGENTS.md`, `ORCHESTRATOR.md`, or `Order.md`.
- **Zero Secrets & Zero Fund Custody (CRITICAL):**
  - NEVER commit `COINGECKO_API_KEY`, `HELIUS_API_KEY`, private keys, or `.env.local`.
  - Fairbook ONLY requests wallet signatures for a read-only **Solana Memo Program** transaction (`MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr`, ~0.000005 SOL fee). NEVER add code that requests SPL token approvals, delegate authority, or fund transfers.
- **Zero Anchor / Rust in P1:** Use Solana Memo Program directly via `@solana/web3.js` (per `DEC-009`, avoid React 18 `@solana/wallet-adapter-react-ui` packages that conflict with React 19 — use a clean injected provider context supporting Phantom, Solflare, and Backpack!).
- **Strict Scope Lock:** Implement ONLY Phase 5 deliverables below (no Phase 6 `/` Leaderboard yet). Keep all 35 existing tests passing!

---

## 3. Phase 5 Deliverables (in `deyoungjohn/fairbook`, branch `feat/phase-5-merkle-memo-verify`)

### 3.1 Salted Merkle Tree Engine (`src/lib/merkle.ts`)
Pure, browser-safe TypeScript module (works in both Node/Vitest and browser via `crypto.subtle.digest('SHA-256', ...)` — you can also export a pure sync or async Web Crypto implementation):
1. `canonicalStringify(value: unknown): string` — deterministic sorted-key JSON serializer.
2. `generateSaltHex(bytes = 32): string` — cryptographically random 32-byte (64-char hex) nonce via `globalThis.crypto.getRandomValues`.
3. `sha256Hex(input: string): Promise<string>` — uses `globalThis.crypto.subtle.digest('SHA-256', ...)` (standard Web Crypto API, works in both Node 18+ and browsers!).
4. `buildSaltedMerkleTree(leaves: unknown[], nonces?: string[])`:
   - If `nonces` is omitted, generates a fresh 32-byte random hex nonce per leaf.
   - Computes each leaf hash as `leafHash = sha256(nonce + ":" + canonicalStringify(leaf))`.
   - Builds a deterministic binary SHA-256 Merkle tree (if a level has an odd number of nodes, duplicate the last node; parent = `sha256(left + ":" + right)`). If `leaves.length === 0`, root = `sha256("fairbook:empty")`.
   - Returns `{ root: string; leaves: Array<{ index: number; nonce: string; data: unknown; canonicalJson: string; hash: string }>; layers: string[][] }`.
5. `verifySaltedMerkleProof(proofLeaves: Array<{ nonce: string; data: unknown }>, expectedRoot: string)`:
   - Recomputes every leaf hash and the Merkle root from scratch via Web Crypto.
   - Returns `{ verified: boolean; recomputedRoot: string; expectedRoot: string; leafCount: number }`.
6. `buildAuditProofPackage(report: TreasuryApiResponse, lpSummaries?: LpCostBasisSummary[], nonces?: string[])`:
   - Builds canonical leaves from `report.valuedHoldings`, `report.quarantinedDust`, and `lpSummaries` (if any), computes the salted Merkle tree, and returns a `FairbookAuditProofPackage` containing `{ schemaVersion: 1, app: 'fairbook', address, periodId: report.valuationTimestamp, policyHash: report.policyHash, policy: report.valuation.policy, spotUsd: Math.round(report.valuation.totalSpotUsd * 100) / 100, larvUsd: Math.round(report.valuation.totalLarvUsd * 100) / 100, merkleRoot, leaves, summary: report.valuation, disclaimer: ACCOUNTING_DISCLAIMER }`.
   - Update `src/lib/export.ts` (`generateAuditProofJson`) or wire `TreasuryWorkstation.tsx` so clicking **"Export JSON Proof"** exports the full salted `FairbookAuditProofPackage` (with nonces + `merkleRoot`!) that can be directly dropped into `/verify/[txSig]`! Keep `tests/export.test.ts` passing.

### 3.2 Mainnet Solana Memo Builder & Parser (`src/lib/memo.ts`)
Pure, browser-safe module using `@solana/web3.js`:
1. `MEMO_PROGRAM_ID = new PublicKey('MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr')`.
2. `MAX_MEMO_BYTES = 566` (and assert Fairbook cert JSON is `< 260` bytes!).
3. `createFairbookMemoCert(input: { periodId: string; merkleRoot: string; spotUsd: number; larvUsd: number; policyHash: string }): FairbookMemoCert`
   - Produces `{ v: 1, app: 'fairbook', period_id, merkle_root, spot_usd: Math.round(spotUsd), larv_usd: Math.round(larvUsd), policy_hash }`.
   - Validates `merkle_root` is 64-char hex, `policy_hash` is 16-char hex, and `Buffer.byteLength(JSON.stringify(cert), 'utf8') < 260`.
4. `buildFairbookMemoInstruction(signer: PublicKey, cert: FairbookMemoCert): TransactionInstruction`
   - Builds a Memo v2 instruction (`programId: MEMO_PROGRAM_ID`, `keys: [{ pubkey: signer, isSigner: true, isWritable: false }]`, `data: Buffer.from(JSON.stringify(cert), 'utf8')`).
5. `buildFairbookMemoTx(signer: PublicKey, cert: FairbookMemoCert): Transaction`
   - Returns `new Transaction().add(buildFairbookMemoInstruction(signer, cert))`.
6. `parseFairbookMemoString(rawMemo: string): FairbookMemoCert | null`
   - Safely parses JSON and validates all required `FairbookMemoCert` fields (`v === 1`, `app === 'fairbook'`, 64-char hex `merkle_root`, 16-char hex `policy_hash`, finite numbers `spot_usd` & `larv_usd`, non-empty `period_id`).
7. `extractFairbookMemoFromTransaction(tx: unknown): { cert: FairbookMemoCert; signerPubkey: string; blockTime: number | null; slot: number | null } | null`
   - Extracts the `spl-memo` instruction data from a `getParsedTransaction` RPC response (supporting both `parsed` string on `spl-memo` program and `logMessages` fallback `"Program log: Memo (len ...): ..."`), validates via `parseFairbookMemoString`, and returns the fee-payer/signer pubkey, `blockTime`, and `slot`.

### 3.3 Wallet Provider & Mainnet Attestation Button (`src/components/WalletProvider.tsx`, `src/components/AttestMemoButton.tsx`)
1. `src/components/WalletProvider.tsx` (`'use client'`):
   - Lightweight React Context supporting injected **Phantom** (`window.phantom?.solana`), **Solflare** (`window.solflare`), and **Backpack** (`window.backpack?.solana`) wallets — zero React 18 peer-dep conflicts (`DEC-009`).
   - Exposes `{ walletName, publicKey, connected, connecting, availableWallets, connect(providerName), disconnect(), signAndSendTransaction(tx, connection) }`.
   - Wrap `src/app/layout.tsx` children with `<WalletProvider>` and show a clean compact wallet connect/disconnect pill in the header!
2. `src/components/AttestMemoButton.tsx` (`'use client'`):
   - Replaces the disabled `"Attest on Solana Mainnet (Phase 5)"` placeholder in `TreasuryWorkstation.tsx`.
   - Builds the salted `FairbookAuditProofPackage` + `FairbookMemoCert` (<260 bytes).
   - If wallet is connected: constructs `buildFairbookMemoTx`, fetches recent blockhash via `NEXT_PUBLIC_SOLANA_RPC_URL` (`https://api.mainnet-beta.solana.com`), prompts the wallet to sign & send the read-only `spl-memo` tx, awaits confirmation, automatically downloads `fairbook-audit-proof.json`, and displays direct links to **Solscan** (`https://solscan.io/tx/${txSig}`) and **`/verify/${txSig}`**!
   - Also provides a subtle **"Preview in Verifier (Demo)"** link to `/verify/demo` so judges without a funded browser wallet can still test the full `/verify/[txSig]` flow + 1-byte tamper test immediately!

### 3.4 Verification API & Public Auditor Verifier (`/api/verify/[txSig]` & `/verify/[txSig]`)
1. `src/app/api/verify/[txSig]/route.ts`:
   - `GET /api/verify/[txSig]`
   - If `txSig === 'demo'`: returns a deterministic, cryptographically valid demo attestation record (matching the demo proof generated from `DEMO_HOLDINGS` so `/verify/demo` works out-of-the-box offline!).
   - Otherwise: validates base58 transaction signature format (`400` if invalid), fetches the confirmed mainnet transaction via Solana RPC (`NEXT_PUBLIC_SOLANA_RPC_URL` or Helius RPC if `HELIUS_API_KEY` is configured on server) using `getTransaction` / `getParsedTransaction` (`maxSupportedTransactionVersion: 0`), parses the `spl-memo` cert via `extractFairbookMemoFromTransaction`, and returns `{ txSig, isDemo: false, confirmed: true, signerPubkey, blockTime, slot, cert, solscanUrl }` (or `404` if tx not found / no Fairbook memo found, `502` on RPC error).
2. `src/app/verify/[txSig]/page.tsx` + `src/components/AuditVerifier.tsx` (`'use client'`):
   - Fetches `GET /api/verify/[txSig]` and displays the onchain certificate card: **Tx Signature** (with Solscan link), **Signer Pubkey**, **Block Time (UTC)**, **Period ID**, **Onchain Spot NAV / LARV**, **Policy Hash**, and **Onchain Merkle Root**.
   - **Drag-and-drop / File Picker** for `fairbook-audit-proof.json` (plus auto-loads the matching demo proof on `/verify/demo`!).
   - Recomputes the salted Merkle root **in the browser** using Web Crypto (`verifySaltedMerkleProof`) and compares it to `cert.merkle_root`:
     - Match -> bold emerald banner **`VERIFIED (Merkle Root Match)`**.
     - Mismatch -> bold rose banner **`TAMPER DETECTED (Merkle Root Mismatch)`** showing the expected onchain root vs. recomputed root side-by-side.
   - **"Simulate 1-Byte Tamper"** button (blueprint §4.4 killer demo feature!):
     - Increments the first holding's `spotUsd` by `+$0.01` in memory and immediately re-runs Web Crypto verification, flipping the banner from **VERIFIED (Match)** to **TAMPER DETECTED (Merkle Root Mismatch)** in `<10ms`, with a **"Reset Clean Proof"** toggle to flip it back!
   - Update `src/app/layout.tsx` nav link so **Verifier** links directly to `/verify/demo`.

### 3.5 Unit Tests (`tests/merkle.test.ts`)
Write thorough offline Vitest tests covering:
- `canonicalStringify`: key-order independence for nested objects.
- `buildSaltedMerkleTree` & `verifySaltedMerkleProof`:
  - Deterministic root given fixed nonces; different nonces produce different roots (privacy preservation).
  - Clean proof verifies `verified: true`.
  - **1-Byte Tamper Test:** mutating a single holding's `spotUsd` by `+$0.01` immediately produces `verified: false` and a completely different `recomputedRoot`.
  - Single-leaf, even-leaf, odd-leaf (3, 5), and empty-leaf tree edge cases.
- `memo.ts`:
  - `createFairbookMemoCert` produces JSON strictly `< 260` bytes.
  - `buildFairbookMemoTx` contains a single instruction targeting `MemoSq4gqABAXKb96qnH8TysNcWxMyWCqXgDLGmfcHr` with read-only signer (`isSigner: true, isWritable: false`) and zero token transfer/approval instructions.
  - `parseFairbookMemoString` accepts valid certs and rejects malformed/wrong-version JSON.
  - `extractFairbookMemoFromTransaction` parses both `spl-memo` parsed instructions and `logMessages` fallback.
- `GET /api/verify/[txSig]`:
  - `/api/verify/demo` returns `200` with valid `cert` whose `merkle_root` matches the demo proof package.
  - Invalid signature returns `400`.

---

## 4. Verification Checklist (Run Before Handoff)

1. In `fairbook` (on branch `feat/phase-5-merkle-memo-verify`):
   - `npx tsc --noEmit` passes with 0 errors
   - `npm test` passes with 0 failures (ALL 5 test files: `cache-and-proxy.test.ts`, `valuation.test.ts`, `lp-reconciler.test.ts`, `export.test.ts`, `merkle.test.ts`)
   - `npm run lint` passes with 0 warnings/errors
   - `npm run build` passes with 0 errors (routes `/`, `/treasury/[address]`, `/verify/[txSig]`, `/api/treasury/[address]`, `/api/lp-basis`, `/api/verify/[txSig]` all build cleanly)
   - Secret scan (`git diff main | grep -iE "CG-|api_key|secret|private_key"`) confirms zero leaked secrets
2. In `fairbook-lab` (on `main`):
   - Append your Phase 5 entry to `MEMORY.md`
   - Log any bugs/quirks/wrong assumptions in `FRICTION_LOG.md` (`FL-XXX` format)
   - Write `handoffs/agent-1-phase-5.md` with exact verification commands/outputs, files changed, exported contracts, and notes for Phase 6.

---

## 5. Cloud Agent Bundle Handoff Protocol

1. **In `deyoungjohn/fairbook`:**
   - Commit cleanly on `feat/phase-5-merkle-memo-verify` (branched off latest `main` `ba6834d`).
   - Export bundle: `git bundle create fairbook-phase-5.bundle main..HEAD`
2. **In `deyoungjohn/fairbook-lab`:**
   - Commit updates locally on `main` (`MEMORY.md`, `FRICTION_LOG.md`, `handoffs/agent-1-phase-5.md`).
   - Export bundle: `git bundle create fairbook-lab-agent-1-phase-5.bundle origin/main..HEAD`
3. Package `fairbook-phase-5.bundle`, `fairbook-lab-agent-1-phase-5.bundle`, and `agent-1-phase-5-handoff.md` into `fairbook-phase-5-handoff.zip`.
