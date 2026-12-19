# README Refresh for More Stars Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** An animated cover, a social preview image, and README copy aimed at English-speaking credit card communities, in both READMEs.

**Architecture:** Two new image assets in `docs/assets/`, produced by throwaway generator scripts kept in the session scratchpad (only the outputs are committed), then edits to `README.md` and `README.zh-CN.md`. No app code changes.

**Tech Stack:** Hand-written SVG with CSS keyframes (base64-embedded JPEG), a Swift/AppKit script for the PNG, GitHub-flavored Markdown with `<picture>`.

**Spec:** `docs/superpowers/specs/2026-12-19-readme-stars-design.md`

## Global Constraints

- Audience: English-speaking credit card communities (r/churning, Hacker News).
- No app code changes; no claims the code doesn't back up. Facts verified: the only network requests download card art (`CardArtStore.swift`); data is one local JSON file; 40 cards / 180 benefits as of December 6, 2026.
- Reset table values (from `catalog.json`): Amex Platinum Uber Cash $15/month, $35 in December · Amex Platinum Resy $100/quarter · Hilton Aspire resort credit $200/half-year · Sapphire Reserve travel credit $300 per cardmember year · Global Entry / TSA PreCheck $120 every 4 years.
- Motion stops under `prefers-reduced-motion: reduce`; `cover.jpg` stays as the fallback.
- SVG must be self-contained: no external `href`, no web fonts (GitHub serves repo SVGs sandboxed; only inline data works). System font stack only.
- No star-count badges; no new issuer branding.

## Review Focus

- GitHub dark theme: the banner is dark by design and must not get a white box or seam on a dark page; the SVG has no opaque margin beyond the art.
- Reduced motion: with the OS setting on, the README shows `cover.jpg` (via `<picture>`), and the SVG itself also freezes if opened directly.
- Non-Apple viewers (Windows/Linux fonts are wider): the pill text must not overflow its capsule; size the capsule with ~20% slack.
- Narrow viewports (GitHub mobile): the cover scales with `width="100%"`; the pill stays legible (font ≥ 26 units in the 1800-wide viewBox).
- Weight: `cover-animated.svg` < 400 KB, `social-preview.png` < 1 MB, so the page doesn't load slower than today.

---

### Task 1: Animated cover SVG

**Files:**
- Create: `docs/assets/cover-animated.svg`
- Scratch (not committed): `<scratchpad>/make_cover_svg.py`

**Interfaces:**
- Produces: `docs/assets/cover-animated.svg`, viewBox `0 0 1800 515`, used by Task 3 and Task 4 as the `<img>` in a `<picture>` whose reduced-motion `<source>` is `docs/assets/cover.jpg`.

- [ ] **Step 1: Write the checks** (`<scratchpad>/check_cover.sh`): `xmllint --noout` passes; `grep -c 'prefers-reduced-motion'` ≥ 1; `grep -Eo 'href="(http|//)'` finds nothing; `grep -c 'data:image/jpeg;base64,'` = 1; file size < 400 KB.
- [ ] **Step 2: Run the checks** — expect FAIL (file missing).
- [ ] **Step 3: Generate the SVG.** The script base64-embeds `docs/assets/cover.jpg` at full 1800×515 and adds: a white→transparent diagonal sheen per card, clipped to polygons fitted to the three card outlines, staggered 0.4 s, 7 s loop (moving ~15% of the loop, resting the rest); 4–6 four-point sparkles (on the navy card's printed stars and in the background) pulsing opacity/scale on 2.5–4 s offsets; a capsule under "for macOS" (left-aligned with the wordmark, y ≈ 420) reading "$90.00 expires this week" with a gold dot, fading in after 1 s, the amount drawn as an odometer (digit strips translated by keyframes). `@media (prefers-reduced-motion: reduce) { * { animation: none !important; } }` with the static frame showing the final state.
- [ ] **Step 4: Run the checks** — expect PASS.
- [ ] **Step 5: Look at it** in the browser pane (file URL inside the project) at desktop width and 375 px; confirm the sheen stays inside the cards and the pill reads cleanly.

### Task 2: Social preview image

**Files:**
- Create: `docs/assets/social-preview.png`
- Scratch (not committed): `<scratchpad>/make_social_preview.swift`

**Interfaces:**
- Produces: a 1280×640 PNG the owner uploads in GitHub Settings → General → Social preview.

- [ ] **Step 1: Write the check:** `sips -g pixelWidth -g pixelHeight` reports 1280 and 640; size < 1 MB.
- [ ] **Step 2: Run it** — expect FAIL (file missing).
- [ ] **Step 3: Render** with AppKit: navy vertical gradient matching the cover (#16244A → #2B3F70), `cover.jpg` drawn at 1280 px wide in the upper part, and below it in white "Never let a credit card credit expire unused." plus a muted line "Free · open source · macOS · 40 cards, 180 credits".
- [ ] **Step 4: Run the check** — expect PASS; open the image to eyeball text placement.
- [ ] **Step 5: Commit** Tasks 1–2 assets: `git add docs/assets/cover-animated.svg docs/assets/social-preview.png && git commit -m "Add animated cover and social preview"`.

### Task 3: English README

**Files:**
- Modify: `README.md`

**Interfaces:**
- Consumes: `docs/assets/cover-animated.svg` (Task 1).

- [ ] **Step 1: Write the check** (`<scratchpad>/check_readme.sh <file>`): every relative `src=`/`srcset=`/`](...)` path in the file exists; every `#anchor` link matches a heading; `cover-animated.svg`, `prefers-reduced-motion` and the five reset-table credits are present.
- [ ] **Step 2: Run it on README.md** — expect FAIL (no animated cover, no table).
- [ ] **Step 3: Edit README.md:** cover becomes `<picture>` with `<source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/cover.jpg">` and `<img src="docs/assets/cover-animated.svg" width="100%">`; add "⭐ If Coupon Book saves you a credit, a star helps other cardholders find it." under the tour caption; add `## Why Coupon Book?` after the intro paragraph with the five-row reset table and one sentence on what the app does about it; add `## FAQ` before `## Build from source` with: Does it connect to my bank? · Where is my data? · Why is the interface in Chinese? · Is it free? · Does it run on Intel Macs? — answers limited to the Global Constraints facts; add `FAQ` to the top nav row.
- [ ] **Step 4: Run the check** — expect PASS.

### Task 4: Chinese README

**Files:**
- Modify: `README.zh-CN.md`

- [ ] **Step 1: Run the Task 3 check on README.zh-CN.md** — expect FAIL.
- [ ] **Step 2: Mirror Task 3 in Chinese:** same `<picture>` cover; star line "⭐ 如果 Coupon Book 帮你省下了一笔福利，点个 Star 能让更多持卡人看到它。"; `## 为什么需要 Coupon Book？` with the same table; `## 常见问题` with the same five questions (the Chinese-UI question becomes "有英文界面吗？"); nav link.
- [ ] **Step 3: Run the check** — expect PASS.
- [ ] **Step 4: Commit:** `git add README.md README.zh-CN.md docs/superpowers/plans/2026-12-19-readme-stars.md && git commit -m "README: animated cover, why section, FAQ and star request"`.

### Task 5: Preview and push

- [ ] **Step 1: Render both READMEs** with `gh api markdown -f mode=gfm -f context=andyzengmath/coupon-book -F text=@README.md` into `.build/readme-preview/` (gitignored) with a `<base>` pointing at the repo, open in the browser pane, check light and dark (`colorScheme`), desktop and 375 px.
- [ ] **Step 2: Push:** `git push origin main`; expected: fast-forward from `ee8c8bc`.
- [ ] **Step 3: Verify on github.com:** open `https://github.com/andyzengmath/coupon-book`; the animated cover plays, links work, dark mode looks right.
