---
name: Fairbook
colors:
  surface: '#f9f9f9'
  on-surface: '#0f172a'
  primary: '#057bfc'
  primary-container: '#f5f8ff'
  secondary: '#2467fd'
  accent: '#2a8ffa'
  outline: '#e2e8f0'
---

# Design System: Fairbook

> Extracted from `UI/ref/landing-page.webp` (sampled pixel values from 2048×9706 reference) and adapted for Fairbook's Solana ASC 820 / LARV treasury analytics platform across both Light Mode (primary editorial aesthetic) and Dark Mode (institutional workstation counterpart).

## 1. Visual Theme & Atmosphere

Fairbook pairs an airy, sunlit SaaS editorial lightness with the precision of an institutional financial ledger. The opening hero washes down from crisp azure sky (`#057BFC`) through soft atmospheric daylight into a clean gallery-white canvas (`#F9F9F9`), keeping generous vertical breathing room (64px–96px section cadence) and restrained chrome so data tables, LARV waterfall charts, and cryptographic verification states carry the visual weight. In dark mode, the same geometric calm translates to deep ink obsidian (`#0B0F17`) and slate-navy surfaces (`#111827`) with identical azure focus accents and zero neon glow clutter.

## 2. Color Palette & Roles

### Primary Foundation (Light Mode — Default)
- **Gallery Mist** (`#F9F9F9`): Root page canvas across external marketing pages, documentation, and in-app workspace background (sampled from reference).
- **Pure Paper** (`#FFFFFF`): Elevated cards, navigation bars on scroll, data tables, and footer surface.
- **Ice Tint** (`#F5F8FF`): Subtle secondary card surface for feature bento tiles, KPI blocks, and inactive filter containers (sampled from reference).
- **Hairline Slate** (`#E2E8F0`): 1px structural borders, table dividers, and input outlines.

### Primary Foundation (Dark Mode Counterpart)
- **Obsidian Ink** (`#0B0F17`): Root dark canvas.
- **Deep Ledger Navy** (`#111827`): Elevated cards, workspace panels, and sticky headers.
- **Muted Slate Surface** (`#1E293B`): Secondary interactive surfaces, tab tracks, and subtle dividers.

### Accent & Interactive
- **Cerulean Signal** (`#057BFC`): Primary brand azure, hero sky zenith, active buttons, active tab pills, and focus rings (sampled from reference).
- **Cobalt Anchor** (`#2467FD`): Secondary gradient terminus for featured cards, FAQ callout panel, and bottom CTA banner (sampled from reference).
- **Daylight Sky** (`#2A8FFA`): Mid-hero atmospheric sky highlight and hover state accent (sampled from reference).
- **Charcoal Spotlight** (`#0C0C0C`): High-contrast dark anchor card used selectively in editorial grids (sampled from reference).

### Typography & Text Hierarchy
- **Midnight Ink** (`#0F172A` light / `#F8FAFC` dark): Primary headlines, KPI numerals, and table primary cells.
- **Slate Body** (`#475569` light / `#CBD5E1` dark): Body prose, descriptions, and secondary table cells (exceeds WCAG AA 4.5:1).
- **Muted Steel** (`#64748B` light / `#94A3B8` dark): Metadata, timestamps, truncated addresses, and disclaimers.

### Functional States (Domain-Specific ASC 820 & Verification)
- **Verified Emerald** (`#059669` light / `#34D399` dark): ASC 820 Level 1, `CG Liquidity Events` source pill, Final Realizable LARV, and Merkle Match verified banner.
- **Caution Amber** (`#D97706` light / `#FBBF24` dark): ASC 820 Level 2, off-hours US equity downgrade (`TSLAx`/`SPYx`), and Demo Snapshot Mode notice.
- **Alert Crimson** (`#E11D48` light / `#FB7185` dark): ASC 820 Level 3, anomalous wash-trade flags, LARV haircut deductions, and 1-Byte Tamper Detected banner.

## 3. Typography Rules

- **Primary Sans Family:** `Inter` (loaded via `next/font/google`) across weights `400` (Regular), `500` (Medium), `600` (Semibold), and `700` (Bold). All financial numbers, balances, percentages, and hashes use `font-variant-numeric: tabular-nums`.
- **Editorial Accent Serif:** `Instrument Serif` (italic, `400`, loaded via `next/font/google`) used sparingly for the signature hero headline emphasis (`"Control One Platform"`), directly echoing the reference's crisp sans + italic serif contrast.
- **Strict 3-Size Body Hierarchy** (below the fold):
  - **Section Heading (`--text-heading`):** `2rem` (`32px`) desktop / `1.5rem` (`24px`) mobile, weight `600`, line-height `1.2`, tracking `-0.025em`.
  - **Body & Controls (`--text-body`):** `0.9375rem` (`15px`), weight `400` (or `500`/`600` for card titles, buttons, and table headers), line-height `1.6`, max measure `65ch`.
  - **Compact Meta (`--text-sm`):** `0.8125rem` (`13px`), weight `400`/`500`, line-height `1.5`, sentence case (no tracked-out ALL CAPS micro-labels).
- **Hero Display Exemption:** Landing H1 at `3.5rem` (`56px`) desktop / `2.5rem` (`40px`) mobile, line-height `1.08`, tracking `-0.03em`.

## 4. Component Stylings

- **Buttons:** Softly rounded (`10px` radius) with brisk `180ms cubic-bezier(0.22, 1, 0.36, 1)` color/background transitions (never `transition: all`). Primary buttons fill solid Cerulean Signal (`#057BFC`) with crisp white text; secondary buttons on light surfaces use Pure Paper (`#FFFFFF`) with a 1px Hairline Slate border; secondary buttons on azure hero/CTA surfaces use solid white with Midnight Ink text.
- **Cards & Containers:** Generously rounded (`16px` radius) on Ice Tint (`#F5F8FF`) or Pure Paper (`#FFFFFF`) with subtle 1px `#E2E8F0` hairline borders and restrained shadow (`0 1px 2px rgba(15, 23, 42, 0.04)`). Featured highlight cards use a clean vertical Cerulean-to-Cobalt gradient (`#057BFC` → `#2467FD`) with crisp white typography. Zero card-in-card cages.
- **Navigation:** Single-line compact desktop bar (`64px` height). On `/`, the hero bleeds seamlessly to `y = 0` behind a borderless header with a centered frosted translucent nav pill (`Home`, `User Guide`, `Docs`, `App`), the Fairbook SVG wordmark on the left, and the Rectangle Theme Toggle + `Launch App` CTA on the right. Inside `/app/*`, the header uses a clean solid surface with 1px bottom hairline, switching between `fairbook-black.svg` (light) and `fairbook-white.svg` (dark).
- **Rectangle Theme Toggle:** Full-page View Transitions vertical rectangle wipe (`clip-path: inset(100% 0 0 0)` → `inset(0 0 0 0)`, `bottom-up` origin) toggling between Light and Dark mode with clean Sun/Moon icons and `prefers-reduced-motion` compliance.
- **Tables & Financial Controls:** Clean horizontal hairline rows without heavy vertical cell borders, `tabular-nums` right-aligned numeric columns, compact pill badges strictly reserved for semantic status (ASC 820 Level 1/2/3, `CG Liquidity Events` vs. `Helius RPC + CG History`, NYSE Market Status).

## 5. Layout Principles

- **Container Width:** `max-w-6xl` (`1152px`) centered with `24px` (`px-6`) horizontal padding.
- **Spacing Scale:** Strict `4px` base grid (`4, 8, 12, 16, 24, 32, 48, 64, 96`). Inner component padding (`20px–24px`) is always tighter than inter-section spacing (`72px–96px`).
- **Section Rhythm (Landing Page):** Full-bleed sky hero with right-bleeding app window → monochrome partner strip → 4-column feature cards (1 active azure card) → 2+3 asymmetric bento showcase → tabbed integration rail with centered Fairbook hub → 2-column open-access vs. roadmap tiers → 3-column editorial spotlight mosaic (dark + azure + light cards) → 2-column FAQ with left azure contact card → full-bleed cobalt CTA banner → 4-column footer.

## 6. Design System Notes for Stitch Generation

- **Atmosphere Descriptors:** "Airy sunlit SaaS editorial meets institutional financial ledger", "cerulean sky zenith fading into gallery mist", "crisp hairline borders and tabular financial numerals".
- **Key Palette References:** Gallery Mist (`#F9F9F9`), Pure Paper (`#FFFFFF`), Ice Tint (`#F5F8FF`), Cerulean Signal (`#057BFC`), Cobalt Anchor (`#2467FD`), Midnight Ink (`#0F172A`), Verified Emerald (`#059669`), Alert Crimson (`#E11D48`).
- **Example Prompt 1 (Hero):** "Design a full-bleed cerulean-to-daylight sky hero (`#057BFC` to `#F9F9F9`) with a borderless top bar, centered frosted nav pill, crisp Inter display headline paired with an italic Instrument Serif accent phrase on the left, two rounded action buttons, and a slightly elevated white financial workstation dashboard window bleeding off the right edge."
- **Example Prompt 2 (Workstation):** "Design an institutional Solana treasury audit workstation on Gallery Mist (`#F9F9F9`) with Pure Paper (`#FFFFFF`) hairline-bordered panels, a 5-card KPI strip using tabular numerals, an SVG waterfall bridge in Cerulean, Crimson, and Emerald, and a sortable ASC 820 table with clean Level 1/2/3 pills and inline lock switches."
- **Iteration Tip:** Preserve quiet chrome—never add decorative glows, neon borders, or pre-heading eyebrow pills; let the azure focal moments and financial data visuals carry contrast.
