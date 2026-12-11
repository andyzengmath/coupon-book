# Wallet Style (Direction A) Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Replace the dark futuristic look with the "卡面钱包 / premium wallet" look from mockup A, following the system light/dark appearance.

**Architecture:** All look lives in `Views/Theme.swift` (tokens, fonts, modifiers, button style, progress bar) and `Views/Components.swift` (shared rows/tiles/card faces). Pages only call those, plus two new dashboard pieces (hero, card rail). One new core helper ranks cards by money left. Colors are dynamic `NSColor`s so one token serves both appearances.

**Tech Stack:** Swift 6, SwiftUI + Swift Charts, macOS 14 target, SwiftPM with Command Line Tools only, Swift Testing.

**Spec:** `docs/superpowers/specs/2026-12-10-wallet-style-design.md`

## Global Constraints

- Target macOS 14: no Liquid Glass APIs (`glassEffect`), no `@Entry`, no `#Preview`; write `@LocalState`, never `@State`.
- Follow the system appearance: no `NSApp.appearance`, no `preferredColorScheme`, no app-wide `.tint(...)` (sidebar selection keeps the system accent).
- Text contrast ≥ 4.5:1 in both appearances; chart graphics ≥ 3:1.
- No glow shadows, gradients in backgrounds, translucent glass panels, neon colors or English HUD labels (ENROLL, MONTHLY, …).
- Chinese UI copy unchanged except where this plan names new copy.
- No git in this project folder: there are no commit steps. Work in `/tmp/cbwork` (iCloud evicts project files); Task 5 syncs back.

## Tokens (exact values, light / dark)

| Token | Light | Dark |
|---|---|---|
| `canvas` | #F5F5F7 | #161618 |
| `surface` | #FFFFFF | #1F1F22 |
| `hairline` | black 8% | white 8% |
| `outline` | black 16% | white 18% |
| `hover` | black 3.5% | white 4.5% |
| `chip` | black 5% | white 7% |
| `label` / `secondaryLabel` / `tertiaryLabel` | #1D1D1F / #6E6E73 / #8E8E93 | #F5F5F7 / #A1A1A6 / #76767B |
| `gold` / `goldWash` / `onGold` | #8A6420 / gold 14% / #FFFFFF | #D9B878 / gold 16% / #1A1406 |
| `ink` / `onInk` | #1D1D1F / #FFFFFF | #E5E5EA / #1D1D1F |
| `track` / `chartNeutral` | black 7% / black 14% | white 10% / white 18% |
| `primaryFill` / `onPrimary` | #1D1D1F / #FFFFFF | #D9B878 / #1A1406 |
| `critical` / `criticalWash` / `criticalText` | #C0392B / critical 14% / #A12A1F | #FF7A6B / critical 16% / #FF8A7D |
| `warning` | #A35200 | #FFB340 |
| `positive` | #1E7F36 | #5BD07A |
| `cardEdge` / `cardShadow` | black 10% / black 16% | white 12% / black 55% |

Category chart colors (both appearances): hotel #5E6AD2, airline #3B82C4, travel #2A9285, dining #B9772E, delivery #C8553D, rideshare #3E91B4, entertainment #9B6BC8, shopping #C75B8A, fitness #469455, membership #A3843F, other #86868B.

## Review Focus

1. System in **light** mode (the app was dark-only until now): leftover white text/strokes vanish on #FFFFFF. Expect every label readable → Task 2 grep for `.white` outside card faces; Tasks 3–4 render light mode and OCR every screen.
2. **Narrow window** (min 900 pt incl. sidebar, detail ≈ 600 pt): hero metrics must move under the big number, not truncate; rail scrolls → Task 3 renders the dashboard at 600 pt detail width and OCR must still find「年费回本」and「用完」.
3. **No card art** (custom card, offline first launch): rail and header fall back to the drawn `CardFace` → Task 3 renders with an empty `CardArt` folder and OCR finds a card name on a drawn face.
4. **Amount shapes** in the hero: whole dollars, zero, thousands, cents → Task 1 `usdParts` test.
5. **Dark prominent buttons**: gold fill with #1A1406 text, sidebar selection still system accent → Task 2 grep (no `.tint(`, no `preferredColorScheme`), Task 3 dark render OCR finds「用完」.

## Verification harness (tooling, outside the project)

`/tmp/cbharness`: `Stubs.swift` (`enum CouponBookApp { static let locale = Locale(identifier: "zh_CN") }`), `main.swift` that builds `AppModel()` (data from `COUPONBOOK_DATA_DIR`), wraps a screen in `NSHostingView` inside an offscreen borderless `NSWindow` whose `appearance` is `.aqua` or `.darkAqua`, applies `.environment(\.colorScheme, …)`, `.environment(\.locale, …)`, `.background(Theme.canvas).walletText()`, spins the run loop ~2 s (card art loads async), then `cacheDisplay` → PNG. Compile: `swiftc -parse-as-library -I .build/debug -L .build/debug -lCouponBookCore -module-name CBHarness` with `AppModel.swift CardArtStore.swift NotificationScheduler.swift Views/*.swift` + harness files. Screens: `dashboard`, `dashboard-narrow` (600 pt), `card` (Amex Platinum), `category`, `stats`, `menubar`, each `-light`/`-dark`. OCR tool `/tmp/cbharness/ocr <png>` (Vision, zh-Hans + en-US) prints recognized lines. Data: copy of `~/Library/Application Support/CouponBook/` (`data.json` + `CardArt/`).

---

### Task 1: Core helpers — per-card money left, hero amount parts

**Files:**
- Modify: `Sources/CouponBookCore/Stats.swift` (`enum Dashboard`)
- Modify: `Sources/CouponBookCore/Amount.swift` (formatting extension)
- Test: `Tests/CouponBookCoreTests/StatsTests.swift` (`DashboardTests`), `Tests/CouponBookCoreTests/AmountTests.swift`

**Interfaces:**
- Produces: `public struct CardRemaining: Identifiable, Hashable, Sendable { public var cardID: UUID; public var remaining: Amount; public var id: UUID { cardID } }`
- Produces: `Dashboard.remainingByCard(_ items: [CreditItem]) -> [CardRemaining]` — same filter as `summary` (actionable, `.usd`, skip multi-year without deadline), cards with zero left dropped, sorted by `remaining` descending, ties keep first appearance in `items`.
- Produces: `Amount.usdParts: (whole: String, cents: String?)` — `usdString` split at the decimal point.

- [ ] **Step 1: Write the failing tests**

```swift
// DashboardTests
@Test func remainingByCardRanksCardsByMoneyLeftNow() {
    let cards = scenario()
    let items = Dashboard.items(cards: cards, now: nyDate(2026, 12, 5), engine: testEngine)
    let ranked = Dashboard.remainingByCard(items)
    #expect(ranked.map(\.cardID) == [cards[1].id, cards[0].id])   // Aspire $200, Platinum $115 (Global Entry, Saks, hidden, archived excluded)
    #expect(ranked.map(\.remaining) == [200, 115])
    let usedUp = UserCard(name: "Hilton", credits: [Credit(name: "Night", period: .cardmemberYear, unit: .count, unitLabel: "晚", amount: 1)])
    #expect(Dashboard.remainingByCard(Dashboard.items(cards: [usedUp], now: nyDate(2026, 12, 5), engine: testEngine)).isEmpty)
}
// AmountTests
@Test func usdPartsSplitsCentsForDisplay() {
    #expect(Amount(hundredths: 125_075).usdParts == ("$1,250", ".75"))
    #expect(Amount(hundredths: 300_000).usdParts == ("$3,000", nil))
    #expect(Amount.zero.usdParts == ("$0", nil))
    #expect(Amount(hundredths: 5).usdParts == ("$0", ".05"))
}
```

- [ ] **Step 2: Run to verify they fail** — `swift test --filter "remainingByCard|usdParts"`; expected: compile error, `remainingByCard` / `usdParts` not found.
- [ ] **Step 3: Implement** `CardRemaining`, `Dashboard.remainingByCard(_:)`, `Amount.usdParts`.
- [ ] **Step 4: Run** `swift test 2>&1 | grep -E "Test run with|✘|failed|error:"` — expected: all tests pass (72).

### Task 2: Wallet theme, shared components, app chrome

**Files:**
- Rewrite: `Sources/CouponBook/Views/Theme.swift`
- Modify: `Sources/CouponBook/Views/Components.swift`, `Sources/CouponBook/CouponBookApp.swift`, `Sources/CouponBook/Views/RootView.swift`
- Modify (mechanical renames only, so the target compiles): `DashboardView.swift`, `CardDetailView.swift`, `StatsView.swift`, `CategoryView.swift`, `MenuBarView.swift`, `AddCardSheet.swift`, `CreditEditorSheet.swift`

**Interfaces:**
- Produces: `Color(light: String, dark: String)`, `Color(light: NSColor, dark: NSColor)` (dynamic `NSColor(name:dynamicProvider:)`, dark when `bestMatch(from: [.darkAqua, .aqua]) == .darkAqua`).
- Produces: `enum Theme` with every token in the table above, same names.
- Produces fonts: `Font.heroAmount` (system 40 semibold), `Font.heroCents` (24 medium), `Font.metricValue` (20 semibold), `Font.pageTitle` (`.title2` semibold).
- Produces modifiers: `.surfaceCard(cornerRadius: CGFloat = 10)` (clip + `surface` fill + 1 pt `hairline` border), `.rowHover()` (`hover` fill while pointer inside), `.cardChrome(width: CGFloat)` (0.5 pt `cardEdge` border + `cardShadow` radius `width*0.05`, y `width*0.025`), `.walletText()` (`foregroundStyle(Theme.label, Theme.secondaryLabel, Theme.tertiaryLabel)`).
- Produces views: `ThinProgressBar(value: Double, tint: Color = Theme.ink, height: CGFloat = 3)`; `WalletButtonStyle(prominent: Bool)` with `.wallet` / `.walletProminent` (radius 6; small 12 pt h10 v3, regular 13 pt h12 v5, large 14 pt h16 v7; prominent = `primaryFill`/`onPrimary` semibold, plain = 1 pt `outline` border + `label`; pressed opacity 0.7; disabled 0.4).
- Changes: `SectionBox(title:trailing:content:)` (drops `code`, `tint`; header = `.headline` title + `.callout` secondary trailing, body `.surfaceCard()`); `DividedRows` divider = `hairline`, default inset 66; `StatTile(title:value:subtitle:systemImage:valueColor: Color = Theme.label, progress:progressLabel:)` (gold `ThinProgressBar` + label, `.surfaceCard()`); `CardArtFace(source:name:issuer:last4:hex:width:)` (drops `interactive`; `.cardChrome`); `CardFace` without `CircuitTraces`; `CategoryIcon` = `chip` square, symbol in `secondaryLabel`; `Pill` = 1 pt outline radius 4, default `secondaryLabel`; `DeadlineBadge` ≤3 `critical`, ≤7 `warning`; `CreditState.color` available `positive`, partial `gold`, others `secondaryLabel`; `PeriodCellState` fill/text: used `ink`/`onInk`, partial `gold`/`onGold`, missed `criticalWash`/`criticalText`, current `goldWash`/`label`, future `chip`/`secondaryLabel`, inactive clear/`tertiaryLabel`.
- Removes: `GlassPanel`, `glassPanel`, `hudCorners`, `HUDCorners`, `hoverGlow`, `SectionTitle`, `AuroraBackground`, `DotGrid`, `NeonProgressBar`, `RingGauge`, `NeonButtonStyle` (`.neon*`), `HolographicCard`, `hudMetric`/`hudTitle`/`hudCode`, `CreditPeriod.hudCode`, `CircuitTraces`, `futuristicChrome()`, forced `NSApp.appearance`, `SidebarBrand`.
- RootView: detail `.background(Theme.canvas).walletText()`; sidebar add button `.wallet`; banners = tint 10% fill + tint 25% border radius 8 (info `secondaryLabel`, warning `warning`, error `critical`).

- [ ] **Step 1: Rewrite Theme.swift and update Components/App/Root as above; mechanically replace removed APIs at call sites** (`.neon`→`.wallet`, `.neonProminent`→`.walletProminent`, `NeonProgressBar`→`ThinProgressBar`, drop `code:`/`tint:`/`interactive:` arguments, `SectionTitle(title: t, …)`→`Text(t).font(.headline)`, `Theme.text`→`Theme.label`, `Theme.muted`→`Theme.secondaryLabel`, `Theme.cyan/violet/emerald/amber/rose` → per Tasks 3–4 or `gold`/`positive`/`warning`/`critical`).
- [ ] **Step 2: Build** `swift build 2>&1 | grep -E "error|warning: .*Views|Compiling|Build complete"` — expected: `Build complete!`, no errors.
- [ ] **Step 3: Grep for leftovers** `grep -rnE "Neon|HUD|hud|Aurora|glass|Holographic|futuristic|darkAqua|preferredColorScheme|\.tint\(|Theme\.(cyan|violet|emerald|amber|rose|pink|text|muted|space|deep|panel)" Sources/CouponBook` — expected: no matches. `grep -rn "\.white" Sources/CouponBook/Views` — expected: only inside `CardFace` / `CardArtFace` artwork overlay.
- [ ] **Step 4: Run tests** — expected: 72 pass.

### Task 3: Dashboard — date line, hero, card rail, wallet rows

**Files:**
- Modify: `Sources/CouponBook/Views/DashboardView.swift`

**Interfaces:**
- Consumes: `Dashboard.remainingByCard`, `Amount.usdParts` (Task 1); tokens, `ThinProgressBar`, `.wallet*`, `.rowHover()`, `.surfaceCard()` (Task 2).
- Produces: `CreditRow.textInset(showCard: Bool) -> CGFloat` = 66 with card thumb (14 pad + 40 thumb + 12), 54 without (14 + 28 icon + 12) — Task 4 uses it for dividers and the punch grid inset.

- [ ] **Step 1: Implement**
  - Date line replaces `StatusLine`: `Text("\(date) · \(n) 张卡 · \(m) 项福利")`, `.subheadline`, secondary.
  - `DashboardHero(summary:stats:year:)`: `ViewThatFits(in: .horizontal)` { HStack(bottom) headline + Spacer + metrics ; VStack(leading) headline / metrics }. Headline: 「本期可用」(subheadline secondary) · `whole` in `.heroAmount` + `cents` in `.heroCents` secondary (monospaced digits) · 「\(count) 项福利 · 7 天内到期 \(amount)」(expiring part `warning` when count > 0). Metrics: 「\(year) 年已使用」 value `used`, gold bar `used/nominal`, caption 「全年面值 \(nominal) · \(pct)%」; 「年费回本」 value `\(payback)%` (or —), gold bar `used/fees` clamped, caption 「年费合计 \(fees)」; each 180 pt wide, separated by 1 pt `hairline` rules.
  - `CardRail(entries: [CardRemaining])`: hidden when empty; horizontal `ScrollView` (no indicators) of 132 pt `CardArtFace` + name (`.caption`, 1 line) + 「剩 \(amount)」(`.caption` semibold, `gold`, monospaced digits); button selects `.card(id)`, `.help(displayNameWithLast4)`; vertical padding 12 inside the scroll view so shadows aren't clipped.
  - Sections unchanged in order; `SectionBox` without codes; `DividedRows` default inset.
  - `CreditRow`: leading `CardThumb(width: 40)` when `showCard`, else `CategoryIcon(size: 28)`; name `.body.medium` + pills (需登记 `gold`, 有条件 default, non-actionable state `state.color`); caption line unchanged; amount column 118 pt: `remaining` semibold + 「/ amount」caption, `ThinProgressBar(value: progress)` 90 pt, `DeadlineBadge`; buttons 「用完」`.walletProminent`, 「记录…」`.wallet`, small; padding h14 v9; `.rowHover()`.
  - `EmptyCardsView` button `.walletProminent`.
- [ ] **Step 2: Build** — expected: `Build complete!`.
- [ ] **Step 3: Render + OCR** `dashboard-light`, `dashboard-dark`, `dashboard-narrow-light` — expected OCR lines include 「本期可用」「年已使用」「年费回本」「需要登记」「月度」「剩 $」「用完」「记录」 in all three; narrow render still contains 「年费回本」.
- [ ] **Step 4: No-art render** with an empty `CardArt/Cache` — expected: OCR finds a drawn card name (e.g. 「Sapphire Reserve」) in the rail area.

### Task 4: Card detail, category, stats, menu bar, sheets

**Files:**
- Modify: `CardDetailView.swift`, `CategoryView.swift`, `StatsView.swift`, `MenuBarView.swift`, `AddCardSheet.swift`, `CreditEditorSheet.swift`

**Interfaces:**
- Consumes: Task 2 components; `CreditRow.textInset(showCard:)` (Task 3).

- [ ] **Step 1: Implement**
  - Card detail: 260 pt `CardArtFace` (no tilt/sheen); name `.pageTitle`; pills issuer/年费/自定义卡片 default, 已归档 `warning`; open-date warning `warning` + `.wallet` button; 「\(year)年价值」`.headline`; tiles 福利面值 · 已使用 (progress used/nominal + %) · 年费 · 净值 (`critical` when negative, progress used/fees); credit `DividedRows(dividerInset: CreditRow.textInset(showCard: false))`, punch grid leading inset same value, trailing 14; history and hidden boxes plain `SectionBox`/`.surfaceCard()`; hidden-row buttons `.wallet`, padding h14; punch cell: no glow, current = 1.5 pt `gold` border.
  - Category: `SectionBox(title: category.displayName, trailing: …)`; empty state secondary.
  - Stats: year header `.pageTitle`; tiles as card detail plus 错过 (`warning` when > 0); by-card chart scale 面值 `chartNeutral`, 已使用 `gold`; grid lines `hairline`; month bars solid `gold`, other months `gold` 45%; donut track `track`, segments category colors, center value `.headline` monospaced; category bars `ThinProgressBar(height: 4, tint: category color)`; table: 错过 `warning` when > 0, 净值 `critical` when negative else primary.
  - Menu bar: `creditcard.fill` in `gold`, title 「Coupon Book」`.headline`, no custom background, `.walletText()`; 「打开 Coupon Book」`.walletProminent`, settings/退出 and row 「用完」`.wallet`.
  - Sheets: 已添加 `positive`, 需登记 `gold`, 有条件 default, selection check `gold`; custom-card preview `CardFace(...).cardChrome(width: 280)`; 已自定义 `gold`.
- [ ] **Step 2: Build** — expected: `Build complete!`, no warnings from these files.
- [ ] **Step 3: Render + OCR** `card`, `category`, `stats`, `menubar` × light/dark — expected lines: card 「年价值」「福利面值」「格子图例」「使用记录」; category 「酒店」「航空」; stats 「各卡福利面值与已使用」「每月使用」「按类别」「按卡片明细」; menubar 「Coupon Book」「打开 Coupon Book」.

### Task 5: Docs, package, ship

**Files:**
- Modify: `README.md` (「### 界面」 section, `Theme.swift` line in the structure list), `docs/design.md` (「界面风格」 row)
- Add: `docs/superpowers/plans/2026-12-10-wallet-style.md` (this plan)

- [ ] **Step 1: Update docs** to describe the wallet look (system light/dark, card-art rail, single gold accent, neutral category icons); remove futuristic wording.
- [ ] **Step 2: Full check** `swift build && swift test 2>&1 | grep -E "Test run with|✘|failed|error:"` — expected: all pass.
- [ ] **Step 3: Sync to the project** with `materialize` (`cp f "$SRC/f.cbsync.tmp" && mv -f`), for every changed file — expected: `cmp` equal for each.
- [ ] **Step 4: Package and relaunch** `bash scripts/build-app.sh`; swap `dist/Coupon Book.app` via ditto to `.app.new`, `codesign --verify`, mv; `kill` the running PID; `open "dist/Coupon Book.app"` — expected: new PID running the new binary.
