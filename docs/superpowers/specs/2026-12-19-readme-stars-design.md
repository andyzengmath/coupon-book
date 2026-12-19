# README refresh for more stars — short design

Date: 2026-12-19 · Status: approved in conversation ("English communities")

## Intent

Get more GitHub stars by making the repo page more striking and more convincing for **English-speaking credit card communities** (r/churning, Hacker News). The README already has a cover banner, a download button and light/dark animated tour GIFs (commit `ee8c8bc`); this change builds on it rather than replacing it.

## Goals

- An animated cover that moves at a glance on the repo page and in link previews of the README.
- A shareable social preview image for when the repo link is posted on Reddit, X or chat apps.
- Copy that explains the problem fast (why credits get lost) and answers the doubts an English reader has (safety, Chinese UI, cost).
- A clear but modest request to star the repo.
- The Chinese README gets the same structure and assets.

## Non-goals and anti-goals

- No app code changes. English localization of the app is a separate project.
- No new claims that the code doesn't back up (network use, data storage, supported cards).
- Not gimmicky: no flashing, no star-count badges at 0 stars, no motion for people who ask for reduced motion.
- No real issuer branding added to new artwork (the cover's cards are already generic).

## Approaches considered

1. **Animate around the existing cover art (chosen).** One SVG that embeds `cover.jpg` and adds a light sweep clipped to the three cards, twinkling sparkles and a small "expires this week" pill. Keeps the polished art; works in GitHub's `<img>` sandbox because everything is inline; CSS animations stop under `prefers-reduced-motion`.
2. Redraw the cards fully in SVG so they can fan in. More motion, but the guilloché and metallic detail of the current art would be lost or would take far longer to match.
3. A second GIF/video banner. Heavier (MBs), blurrier text, and no reduced-motion control.

## Design

- `docs/assets/cover-animated.svg`: 1800×515 viewBox, `cover.jpg` embedded as base64; animations: diagonal sheen across each card (clip paths fitted to the card outlines, staggered, ~6 s loop with long rests), 4-point sparkles pulsing on the navy card and in the background, and a pill under "for macOS" reading "$90.00 expires this week" that fades in with a counting-up amount. System font stack only. One file serves light and dark (the banner is dark by design). `cover.jpg` stays as the reduced-motion fallback via `<picture>`.
- `docs/assets/social-preview.png`: 1280×640, cover art on the same navy gradient with the tagline and "Free · open source · macOS". Uploaded by the owner in Settings → General → Social preview (GitHub has no API for it).
- README.md (English): animated cover at the top; a short "Why Coupon Book?" section with the reset table (Uber Cash monthly with $35 in December, Resy quarterly, Hilton resort semiannual, Sapphire Reserve travel credit on the card anniversary, Global Entry every 4 years) right after the tour; a one-line star request under the tour caption; an FAQ before the build section (Does it connect to my bank? Where is my data? Why is the interface in Chinese? Is it free? Intel support?). Existing sections otherwise unchanged.
- README.zh-CN.md: the same additions in Chinese.

## Left to the builder

Exact sheen timing and colors, sparkle positions, copy polish within the facts above, and how the pill's counter animates.
