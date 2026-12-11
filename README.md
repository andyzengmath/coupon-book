<div align="center">

<img src="docs/assets/icon.png" width="128" height="128" alt="Coupon Book app icon">

# Coupon Book

### Never let a credit-card credit expire unused.

A native macOS app for the “coupon book” that comes with premium US credit cards —<br>
hotel and airline credits, monthly Uber, DoorDash and Grubhub credits, and everything in between.

<a href="https://github.com/andyzengmath/coupon-book/releases/latest"><img alt="Download Coupon Book for macOS" src="https://img.shields.io/github/v/release/andyzengmath/coupon-book?style=for-the-badge&logo=apple&logoColor=white&label=Download%20for%20macOS&color=1D1D1F"></a>

<img alt="macOS 14 or later" src="https://img.shields.io/badge/macOS-14%2B-111111?logo=apple&logoColor=white">
<img alt="Universal app for Apple silicon and Intel" src="https://img.shields.io/badge/Apple%20silicon%20%2B%20Intel-universal-555555">
<img alt="Swift 6 and SwiftUI" src="https://img.shields.io/badge/Swift%206-SwiftUI-F05138?logo=swift&logoColor=white">
<img alt="Interface language: Simplified Chinese" src="https://img.shields.io/badge/UI-%E7%AE%80%E4%BD%93%E4%B8%AD%E6%96%87-8A6420">
<a href="LICENSE"><img alt="MIT License" src="https://img.shields.io/badge/license-MIT-8A6420"></a>

**English** · [简体中文](README.zh-CN.md)

</div>

<br>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.png">
  <img alt="The Coupon Book dashboard: $2,505.10 available this period, $90 expiring within 7 days, a row of cards sorted by the money left on them, and the credits that still need enrollment" src="docs/assets/hero-light.png">
</picture>

<p align="center"><sub>Screenshots use made-up demo data. The app follows your Mac’s light or dark appearance, and so do these screenshots.</sub></p>

## Why Coupon Book?

Premium cards only pay for themselves if you actually use their credits, and every credit runs on its own clock:

| Credit | Resets |
|---|---|
| $15 Uber Cash (Amex Platinum) | every month, $35 in December |
| $100 Resy (Amex Platinum) | every quarter |
| $200 Hilton resort credit (Hilton Aspire) | every six months |
| $300 travel credit (Chase Sapphire Reserve) | every year on your card anniversary |
| $120 Global Entry / TSA PreCheck | every four years |

Miss a month and that money is gone. Coupon Book keeps every credit in one place, shows what’s left right now and what expires this week, reminds you before money disappears, and tells you whether each card earned back its annual fee.

> [!NOTE]
> The interface is in **Simplified Chinese**: the built-in catalog comes from the Chinese-language [US Credit Card Guide (北美信用卡指南)](https://www.uscreditcardguide.com/). Card and merchant names stay in English, and a [glossary](#interface-glossary) below translates the labels you’ll use most.

## Features

### Everything that’s left, at a glance

- **Available this period** in big type, with how much **expires within 7 days**
- **This year so far**: credits used against their face value, and how much of your annual fees they have paid back
- Your cards **ranked by the money still on them** — click one to open it
- Credits grouped into *needs enrollment*, *expiring soon*, monthly, quarterly, semiannual and yearly, each with one-click **用完** (use all) and **记录…** (record)

### A punch card for every credit

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/card-dark.png">
  <img alt="Card details for a Chase Sapphire Reserve: the card face, this year’s value, and a month-by-month punch grid for each monthly DoorDash and Lyft credit" src="docs/assets/card-light.png">
</picture>

- One cell per month, quarter or half-year: filled when used, gold when partly used, red when missed — click a cell to record a use for that period
- A year-by-year usage history you can edit, delete and undo
- Each card’s value for the year: face value, used, missed, annual fee and net value

### Did the annual fee pay for itself?

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/stats-dark.png">
  <img alt="Yearly statistics: face value, used, missed, fees and net value, with bars comparing each card’s credits to what was used, usage by month and a breakdown by category" src="docs/assets/stats-light.png">
</picture>

- Face value, used, missed, fees, net value and payback for any year
- Per-card bars, usage by month, and a breakdown by category: hotel, airline, travel, dining, delivery, rideshare, entertainment, shopping, fitness and memberships

### Reminders and a menu bar panel

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/menubar-dark.png">
    <img width="400" alt="The menu bar panel: what is available now, the credits that expire first, each with a one-click use-all button" src="docs/assets/menubar-light.png">
  </picture>
</p>

- Notifications 1–30 days before a credit expires (3 days at 9:00 by default), plus an optional last-day reminder — only for credits that still have a balance, combined into one notification per day
- A menu bar panel with what’s available and the credits that expire first, each one click from **用完**

### A built-in catalog: 40 cards, 180 credits

- American Express, Chase, Citi, Capital One, Bank of America, U.S. Bank and Bilt, compiled from [US Credit Card Guide](https://www.uscreditcardguide.com/) and the issuers’ websites, current as of **December 6, 2026**
- Search by English name, Chinese name or issuer, then tick the credits you want to track
- Every schedule: monthly, quarterly, semiannual, calendar year, cardmember year (from your open date), every *N* years and one-time, with month-by-month amounts such as $35 of Uber Cash in December
- Vouchers that arrive separately are tracked separately, like the two $10 DoorDash promos each month on Sapphire Reserve
- Free nights, companion certificates and other perks are counted, not priced
- Official card art for every catalog card, a choice of designs when a card has several, your own photo, or a plain color
- Custom cards and custom credits for anything the catalog doesn’t cover
- Each launch brings catalog updates to your cards, while your edits, usage, enrollment and notes stay exactly as you left them

<details>
<summary><b>All 40 cards in the catalog</b></summary>
<br>

| Issuer | Card | Annual fee | Credits | Biggest credits |
|---|---|---:|---:|---|
| American Express | American Express Platinum Card | $895 | 13 | Lodging Credit $300/half-year; Resy Credit $100/quarter; Digital Entertainment Credit $25/mo |
| American Express | American Express Gold Card | $325 | 4 | Uber Cash $10/mo; Dining Credit $10/mo; Resy Credit $50/half-year |
| American Express | American Express Classic Green Card | $150 | 1 | CLEAR Plus Credit $219/yr |
| American Express | The Business Platinum Card from American Express | $895 | 13 | American Express One AP Fee Credit\* $2,400/yr; Amex Travel Online Flight Credit\* $1,200/yr; Dell Bonus Credit\* $1,000/yr |
| American Express | American Express Business Gold Card | $375 | 4 | ChatGPT Business Credit $300/yr; Business Flexible Credit $20/mo; Walmart+ Credit $12.95/mo |
| American Express | Blue Cash Preferred Card from American Express | $95 | 1 | Disney Streaming Credit $10/mo |
| American Express | Blue Cash Everyday Card from American Express | $0 | 1 | Disney Streaming Credit $7/mo |
| American Express | Hilton Honors American Express Aspire Card | $550 | 6 | Hilton Resort Credit $200/half-year; CLEAR+ Credit $219/yr; Flight Credit $50/quarter |
| American Express | Hilton Honors American Express Surpass Card | $150 | 2 | Hilton Credit $50/quarter |
| American Express | Hilton Honors American Express Business Card | $195 | 1 | Hilton Credit $60/quarter |
| American Express | Marriott Bonvoy Brilliant American Express Card | $650 | 4 | Dining Credit $25/mo |
| American Express | Delta SkyMiles Reserve American Express Card | $650 | 7 | Resy Credit $20/mo; Delta Stays Credit $200/yr; Rideshare Credit $10/mo |
| American Express | Delta SkyMiles Platinum American Express Card | $350 | 5 | Delta Stays Credit $150/yr; Resy Credit $10/mo; Rideshare Credit $10/mo |
| American Express | Delta SkyMiles Gold American Express Card | $150 | 3 | Delta Flight Credit ($10K Spend)\* $200/yr; Rideshare Credit\* $10/mo; Delta Stays Credit $100/yr |
| Chase | Chase Sapphire Reserve | $795 | 12 | The Edit Hotel Credit $500/yr; Southwest Airlines Credit\* $500/yr; Annual Travel Credit $300/cardmember yr |
| Chase | Chase Sapphire Preferred | $95 | 3 | DoorDash Non-Restaurant Promo $10/mo; Chase Travel Hotel Credit $100/cardmember yr |
| Chase | Chase Sapphire Reserve for Business | $795 | 13 | The Edit Hotel Credit $500/yr; The Edit Additional Hotel Credit $500/yr; Southwest Airlines Credit\* $500/yr |
| Chase | Chase Freedom Unlimited | $0 | 0 | — |
| Chase | Chase Freedom | $0 | 0 | — |
| Chase | United Club Card | $695 | 9 | Renowned Hotels and Resorts Credit $200/cardmember yr; JSX Credit $200/cardmember yr; Rideshare Credit $12/mo (Dec $18) |
| Chase | United Quest Card | $350 | 11 | United TravelBank Cash $200/cardmember yr; Renowned Hotels and Resorts Credit $150/cardmember yr; JSX Credit $150/cardmember yr |
| Chase | United Explorer Card | $150 | 9 | Instacart Credit $10/mo; United Hotels Credit $100/cardmember yr; JSX Credit $100/cardmember yr |
| Chase | Marriott Bonvoy Boundless Credit Card | $95 | 3 | DoorDash Non-Restaurant Promo $10/mo; Airline Statement Credit $50/half-year |
| Chase | IHG One Rewards Premier Credit Card | $150 | 7 | DoorDash Non-Restaurant Promo $10/mo; Instacart Credit $10/mo; Food & Beverage Reward $25/quarter |
| Chase | World of Hyatt Credit Card | $95 | 3 | DoorDash Non-Restaurant Promo $10/mo |
| Chase | The Ritz-Carlton™ Credit Card | $450 | 4 | Airline Incidental Credit $300/yr |
| Chase | Prime Visa | $0 | 0 | — |
| Capital One | Capital One Venture X Rewards Credit Card | $395 | 2 | Capital One Travel Credit $300/cardmember yr |
| Capital One | Capital One Venture X Business Card | $395 | 2 | Capital One Business Travel Credit $300/cardmember yr |
| Citi | Citi Strata Elite Card | $595 | 5 | Annual Hotel Benefit $300/yr; Splurge Credit $200/yr; Blacklane Credit $100/half-year |
| Citi | Citi Strata Premier Card | $95 | 1 | Annual Hotel Savings\* $100/yr |
| Citi | Citi / AAdvantage Executive World Legend Mastercard | $695 | 8 | AA Vacations Credit $250/half-year; inKind Dining Credit $100/half-year; Lyft Credit\* $15/mo |
| Citi | Citi / AAdvantage Globe™ Mastercard | $350 | 6 | Turo Credit $240/yr; Splurge Credit $100/yr; Inflight Purchase Credit $100/yr |
| Citi | Citi / AAdvantage Platinum Select World Elite Mastercard | $99 | 3 | American Airlines Flight Discount\* $125/cardmember yr; Inflight Purchase Credit $100/yr |
| U.S. Bank | U.S. Bank Altitude Reserve Visa Infinite Card | $400 | 2 | Travel Credit $325/cardmember yr |
| Bank of America | Atmos™ Rewards Summit Visa Infinite Card | $395 | 5 | 25k Global Companion Award (1/cardmember yr); 100k Global Companion Award\* (1/cardmember yr) |
| Bank of America | Bank of America Premium Rewards Elite Credit Card | $550 | 3 | Airline Incidental Credit $300/yr; Lifestyle Credit $150/yr |
| Bank of America | Bank of America Premium Rewards Credit Card | $95 | 2 | Airline Incidental Credit $100/yr |
| Bank of America | Bank of America Customized Cash Rewards Credit Card | $0 | 0 | — |
| Bilt | Bilt Palladium Card | $495 | 2 | Bilt Travel Hotel Credit $200/half-year; Bilt Cash $200/yr |

\* Has a condition, such as a spending threshold. Many cards also include Global Entry / TSA PreCheck every four years, which is left out above. Cards with no credits are cash-back or points cards; they are in the catalog so you can still track their fees and notes.

</details>

### Yours, on your Mac

- Everything lives in one JSON file on your Mac — no account, no cloud, no tracking. The only network requests download card art.
- Automatic backup, recovery from a damaged file, import and export, and undo for every change to cards, credits and usage
- Light and dark appearance, keyboard shortcuts, and text colors with at least 4.5:1 contrast in both

## Install

1. Download **Coupon-Book-1.0.0-macOS.zip** from the [latest release](https://github.com/andyzengmath/coupon-book/releases/latest).
2. Unzip it and drag **Coupon Book** into your **Applications** folder.
3. Open it. Coupon Book is free and open source but not notarized by Apple, so the first time macOS warns that it can’t verify the app. Close the warning, open **System Settings → Privacy & Security**, and click **Open Anyway** next to the message about Coupon Book.

   Or, in Terminal: `xattr -dr com.apple.quarantine "/Applications/Coupon Book.app"`

Requires macOS 14 Sonoma or later, on Apple silicon or Intel.

## Getting started

1. Press **⌘N** and search the catalog for your card. Tick the credits you want to track.
2. For cards with cardmember-year credits, like the $300 travel credit on Sapphire Reserve, enter the card’s **open date** (开卡日期). Without it those credits reset on January 1.
3. Used a credit? Click **记录…** and enter the amount, or **用完** to record the whole remaining balance for this period. You can also click a cell in a card’s punch grid.
4. Allow notifications when macOS asks, to get reminders before credits expire.

### Interface glossary

| Label | Meaning | | Label | Meaning |
|---|---|---|---|---|
| 概览 | Overview | | 用完 | Use all (record the remaining balance) |
| 按类别 | By category | | 记录… | Record a use… |
| 年度统计 | Yearly statistics | | 需登记 | Needs enrollment |
| 我的卡片 | My cards | | 本期可用 | Available this period |
| 添加卡片 | Add card | | 7 天内到期 | Expires within 7 days |
| 开卡日期 | Card open date | | 年费回本 | Annual fee paid back |
| 月度 / 季度 / 半年度 | Monthly / quarterly / semiannual | | 剩 *N* 天 | *N* days left |
| 年度（自然年） | Calendar year | | 年度（会员年） | Cardmember year |

### Keyboard shortcuts

| Shortcut | Action |
|---|---|
| ⌘N | Add a card |
| ⌘1 / ⌘2 / ⌘3 | Overview / By category / Yearly statistics |
| ⌘R | Refresh — recalculate the current periods and reminders |
| ⇧⌘E | Export data (import is in the File menu) |
| ⌘Z | Undo |
| ⌘, | Settings |

## Build from source

Only the Xcode Command Line Tools are needed (`xcode-select --install`); Xcode itself is not.

```bash
git clone https://github.com/andyzengmath/coupon-book.git
cd coupon-book
swift test                                # 72 tests: periods, statistics, reminders, catalog, storage
scripts/build-app.sh --install            # build “Coupon Book.app” and copy it to ~/Applications
scripts/build-app.sh --universal --zip    # Apple silicon + Intel build, plus the release zip in dist/
```

`swift run` starts the app straight from the build folder while developing. Reminders need the packaged app, because macOS only lets apps with a bundle ID post notifications.

## Your data

| Path | Contents |
|---|---|
| `~/Library/Application Support/CouponBook/data.json` | All cards, credits, usage and settings, created on your first change |
| `data.json.bak` | The previous version, refreshed on every save |
| `CardArt/` | Downloaded card art (safe to delete; it downloads again) and pictures you imported |
| `catalog.json` *(optional)* | Replaces the built-in catalog — see below |

Export writes the same JSON format, handy for backups or moving to another Mac. If the data file is damaged, it is moved aside and the backup is restored automatically. To try things out without touching your data, point the app at another folder:

```bash
open --env COUPONBOOK_DATA_DIR=/tmp/couponbook-test "/Applications/Coupon Book.app"
```

<details>
<summary><b>Updating the catalog</b></summary>
<br>

Cards added from the catalog remember their catalog entry. On every launch they pick up new credits and changed amounts, periods and descriptions. Your usage, enrollment, hidden credits, notes, nicknames, card numbers, open dates, card faces and any credit you edited stay as they are; **恢复目录默认** (restore catalog default) in the credit editor undoes your edits.

There are two ways to update the catalog:

1. Edit `Sources/CouponBookCore/Resources/catalog.json` and rebuild.
2. Put a `catalog.json` in the same format into the data folder. It replaces the built-in catalog entirely, so start from a copy of the bundled file.

The file is validated on load; problems show up as a banner at the top of the window, and an unreadable file falls back to the built-in catalog. One card with one credit looks like this:

```json
{
  "version": 1,
  "updated": "2026-12-06",
  "source": "北美信用卡指南",
  "sourceURL": "https://www.uscreditcardguide.com/",
  "cards": [
    {
      "id": "amex-platinum",
      "name": "American Express Platinum Card®",
      "shortName": "Amex Platinum",
      "nameZh": "运通白金卡",
      "issuer": "American Express",
      "annualFee": 895,
      "colorHex": "#B9BEC5",
      "sourceURL": "https://www.uscreditcardguide.com/amex-platinum/",
      "credits": [
        {
          "id": "uber-cash",
          "name": "Uber Cash",
          "nameEn": "Uber Cash",
          "category": "rideshare",
          "period": "monthly",
          "amount": 15,
          "monthOverrides": { "12": 35 },
          "merchants": ["Uber", "Uber Eats"],
          "enrollmentRequired": true
        }
      ]
    }
  ]
}
```

- `period`: `monthly`, `quarterly`, `semiannual`, `annual` (calendar year), `cardmemberYear`, `multiYear` (with `periodYears` ≥ 2) or `oneTime`
- `category`: `hotel`, `airline`, `travel`, `dining`, `delivery`, `rideshare`, `entertainment`, `shopping`, `fitness`, `membership` or `other`
- `unit`: `usd` (default) or `count`, with an optional `unitLabel` such as 晚 (nights)
- Optional: `conditional`, `validFrom` / `validUntil` (`yyyy-MM-dd`, inclusive), `notes`, `art` (card images; the first is the default) and `replaces` (old credit ids when one credit is split into several)

The full definitions are in [`Models.swift`](Sources/CouponBookCore/Models.swift) and the validation rules in [`Catalog.swift`](Sources/CouponBookCore/Catalog.swift). The [Chinese README](README.zh-CN.md#福利目录更新) documents every field.

</details>

## How it’s built

```
Sources/
  CouponBookCore/      Pure logic, no UI, fully tested
    Periods.swift        When each credit resets: month, quarter, half-year, calendar year, cardmember year, every N years
    Stats.swift          Yearly statistics, fee payback, the dashboard’s groups and card ranking
    Reminders.swift      Which reminders to send, and when
    Catalog.swift        Loading, validating and syncing the built-in catalog
    DataStore.swift      JSON storage with backup and recovery
    Resources/catalog.json
  CouponBook/          The SwiftUI app: windows, menu bar, notifications, card art, views
    Views/Theme.swift    The “wallet” look: light and dark colors, type, buttons, progress bars
Tests/CouponBookCoreTests/
scripts/build-app.sh   Builds, signs and packages “Coupon Book.app” — no Xcode required
docs/design.md         Design notes (Chinese)
```

## Disclaimer

Credit card benefits change often. The catalog is a convenience, not an authority — always check your card’s terms. Every catalog card links to its US Credit Card Guide page so you can confirm the latest details.

Coupon Book is an independent project. It is not affiliated with or endorsed by American Express, Chase, Citi, Capital One, Bank of America, U.S. Bank, Bilt or US Credit Card Guide. Card names and card art belong to their owners; the app downloads card art from issuer and card-review websites only to show it on your Mac, and none of it is included in this repository.

## License

[MIT](LICENSE) © 2026 AndyZ
