<h1 align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/cover.jpg">
    <img src="docs/assets/cover-animated.svg" width="100%" alt="Coupon Book for macOS">
  </picture>
</h1>

<p align="center">
  <strong>Which card perks expire this week?</strong><br>
  Track US credit card benefits on your Mac and see which cards earn back their annual fee.
</p>

<p align="center">
  <a href="https://github.com/andyzengmath/coupon-book/releases/download/v1.0.0/Coupon-Book-1.0.0-macOS.zip"><img src="docs/assets/download-en.png" width="232" alt="Download Coupon Book 1.0.0 for macOS (ZIP)"></a><br>
  <sub>macOS 14+ · Apple silicon &amp; Intel · Simplified Chinese UI</sub>
</p>

<p align="center">
  <a href="#install">Install</a> &nbsp;·&nbsp;
  <a href="#supported-cards">All 40 cards</a> &nbsp;·&nbsp;
  <a href="#faq">FAQ</a> &nbsp;·&nbsp;
  <a href="#build-from-source">Build</a> &nbsp;·&nbsp;
  <a href="README.zh-CN.md">简体中文</a>
</p>

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/hero-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/tour-dark.gif">
  <img src="docs/assets/tour-light.gif" alt="Coupon Book shows $90 expiring in the next seven days, opens a Sapphire Reserve monthly credit history, then compares credits used across six cards.">
</picture>

<p align="center"><sub>Tour with sample data · <a href="#screenshots">View screenshots</a></sub></p>

<p align="center">⭐ If Coupon Book saves you a credit, a star helps other cardholders find it.</p>

Coupon Book is a free, open-source Mac app with **40 US credit cards and 180 benefits** built in. You log each use manually. Your records stay on your Mac, and you can get started without an account or bank login.

## Why Coupon Book?

Premium cards come with credits that reset on different clocks, and an unused credit is gone when its period ends:

| Credit | Amount and reset |
|---|---|
| Amex Platinum Uber Cash | $15/month, $35 in December |
| Amex Platinum Resy | $100/quarter |
| Hilton Aspire resort credit | $200/half-year |
| Sapphire Reserve travel credit | $300 per cardmember year |
| Global Entry / TSA PreCheck | $120 every 4 years |

Coupon Book tracks each reset date, shows what is left this period and what expires in the next seven days, and reminds you before it is gone.

## Install

1. Download [Coupon Book 1.0.0 for macOS](https://github.com/andyzengmath/coupon-book/releases/download/v1.0.0/Coupon-Book-1.0.0-macOS.zip) or check the [latest release](https://github.com/andyzengmath/coupon-book/releases/latest).
2. Unzip the download and drag **Coupon Book** to **Applications**.
3. Open the app. The release uses an ad hoc signature and lacks Apple notarization. If macOS displays a verification warning, dismiss it, then go to **System Settings → Privacy & Security** and choose **Open Anyway** next to Coupon Book.

### Track your first credit

1. Press **⌘N** and search by card name or issuer. Select the benefits you want to track.
2. Enter the **open date** (开卡日期) for benefits that reset on your card anniversary. If you skip this step, Coupon Book uses January 1.
3. Click **记录…** to log a partial amount or **用完** to mark the remaining balance as used. For example, logging $6 of a $15 monthly credit leaves $9 for the rest of the month.
4. Allow notifications to get a reminder before a credit expires. The default is three days in advance at 9 a.m.

The app uses Simplified Chinese. The [interface glossary](#interface-glossary) translates the most common controls.

## Screenshots

### What can I still use?

The dashboard ranks your cards by remaining value, flags credits that need enrollment and shows what expires in the next seven days. The menu bar lets you mark a credit as used without opening the main window.

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/menubar-dark.png">
    <img width="400" alt="Menu bar showing upcoming deadlines for Uber Cash, DoorDash and other credits, with a Use all button for each." src="docs/assets/menubar-light.png">
  </picture>
</p>

<details>
<summary><b>View the full dashboard</b></summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.png">
  <img alt="Six cards ranked by available balance, followed by credits that require enrollment and credits expiring soon." src="docs/assets/hero-light.png">
</picture>

Set reminders 1–30 days ahead and add an optional last-day alert. Coupon Book combines all credits due for a reminder that day into one notification and skips those you’ve used up.

</details>

### Did I use this month’s credit?

Each row is a punch card for one benefit. Select a month, quarter or half-year to record a use. Gold marks partial use, red marks a missed credit, and a solid cell marks a fully used credit. You can edit, delete or undo entries in the card’s history.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/card-dark.png">
  <img alt="Monthly grid on Sapphire Reserve showing one of two DoorDash vouchers already used in November." src="docs/assets/card-light.png">
</picture>

### Did the credits cover the annual fee?

In this example, the six cards have **$5,198.35** in recorded credits and **$3,010** in fees, leaving **$2,188.35** in net value. Pick a year to compare cards, see missed credits and explore usage by month and category.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/stats-dark.png">
  <img alt="Yearly statistics showing $2,188.35 in net value, a comparison by card, monthly totals and a breakdown by benefit category." src="docs/assets/stats-light.png">
</picture>

## Supported cards

The bundled catalog covers American Express, Chase, Citi, Capital One, Bank of America, U.S. Bank and Bilt. It includes **40 cards and 180 benefits** as of **December 6, 2026**, compiled from issuer websites and [US Credit Card Guide (北美信用卡指南)](https://www.uscreditcardguide.com/).

- **Different reset dates.** Track monthly, quarterly, semiannual, calendar-year, cardmember-year, multi-year and one-time benefits. Amounts can vary by month.
- **Separate vouchers.** Use one $10 DoorDash voucher on Sapphire Reserve and the other stays available. Free nights and companion certificates are counted in their own units.
- **Custom cards and benefits.** Search in English or Chinese, choose a card design, import a picture or use a solid color. Add your own cards and credits or edit the built-in ones.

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

## Help improve Coupon Book

Missing a benefit or found a new reset date? [Open an issue](https://github.com/andyzengmath/coupon-book/issues/new) with the card name and a link to the issuer’s terms.

If Coupon Book helped you catch a credit before it expired, consider giving the project a **star** on GitHub.

## Interface glossary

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

## FAQ

**Does it connect to my bank?**<br>
No. There is no account and no bank login or connection. You log each use yourself.

**Where is my data?**<br>
In one JSON file on your Mac, in `~/Library/Application Support/CouponBook`. The only network requests download card art. See [Your data](#your-data).

**Why does macOS warn that it can't verify the app?**<br>
The release has an ad hoc signature and isn't notarized by Apple, so macOS can't verify who made it. Dismiss the warning, then go to **System Settings → Privacy & Security** and choose **Open Anyway** next to Coupon Book. All of the source is in this repository, and you can [build the app yourself](#build-from-source).

**Why is the interface in Chinese?**<br>
There's no English interface. The built-in catalog is compiled largely from the Chinese-language [US Credit Card Guide (北美信用卡指南)](https://www.uscreditcardguide.com/), and its notes are in Chinese. Card and merchant names stay in English, and the [interface glossary](#interface-glossary) translates the controls.

**Is it free?**<br>
Yes. Coupon Book is free and open source under the [MIT License](LICENSE).

**Does it run on Intel Macs?**<br>
Yes. The 1.0.0 release runs on macOS 14+ on Apple silicon and Intel.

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

Coupon Book saves your cards, usage and settings in a local JSON file. The app downloads card images on demand. You can undo changes to cards, benefits and usage with **⌘Z**.

| Path | Contents |
|---|---|
| `~/Library/Application Support/CouponBook/data.json` | All cards, credits, usage and settings, created on your first change |
| `data.json.bak` | The previous version, refreshed on every save |
| `CardArt/Cache/` | Downloaded card images, which the app can fetch again |
| `CardArt/Custom/` | Pictures you imported |
| `catalog.json` *(optional)* | Replaces the built-in catalog — see below |

Export saves your records as JSON. To move custom card images to another Mac too, copy the entire data folder. If the data file is damaged, Coupon Book moves it aside and restores the backup automatically.

To try the app with a separate set of records, point it at another folder.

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
