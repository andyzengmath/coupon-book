<h1 align="center">
  <picture>
    <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/cover.jpg">
    <img src="docs/assets/cover-animated.svg" width="100%" alt="Coupon Book macOS 版">
  </picture>
</h1>

<p align="center">
  <strong>这周有哪些信用卡福利快过期了？</strong><br>
  在 Mac 上管理美国信用卡福利，记下每笔报销，看看哪张卡赚回了年费。
</p>

<p align="center">
  <a href="https://github.com/andyzengmath/coupon-book/releases/download/v1.0.0/Coupon-Book-1.0.0-macOS.zip"><img src="docs/assets/download-zh.png" width="192" alt="下载 Coupon Book 1.0.0 macOS 版（ZIP）"></a><br>
  <sub>macOS 14 及以上 · 支持 Apple 芯片和 Intel · 简体中文界面</sub>
</p>

<p align="center">
  <a href="#下载安装">安装</a> &nbsp;·&nbsp;
  <a href="#内置卡片">全部 40 张卡</a> &nbsp;·&nbsp;
  <a href="#常见问题">常见问题</a> &nbsp;·&nbsp;
  <a href="#开发与打包">源码编译</a> &nbsp;·&nbsp;
  <a href="README.md">English</a>
</p>

<picture>
  <source media="(prefers-reduced-motion: reduce) and (prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.png">
  <source media="(prefers-reduced-motion: reduce)" srcset="docs/assets/hero-light.png">
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/tour-dark.gif">
  <img src="docs/assets/tour-light.gif" alt="从概览中看到 7 天内有 $90 福利到期，点开 Sapphire Reserve 查看逐月使用记录，再到年度统计比较 6 张卡的回本情况。">
</picture>

<p align="center"><sub>动画使用虚构的演示数据 · <a href="#截图">查看静态截图</a></sub></p>

<p align="center">⭐ 如果 Coupon Book 帮你省下了一笔福利，点个 Star 能让更多持卡人看到它。</p>

Coupon Book 是一款免费开源的 Mac 应用，内置 **40 张美国信用卡、180 项福利**。手动记下每次使用的金额，记录保存在自己的 Mac 上。无需注册账号，也无需登录网银。

## 为什么需要 Coupon Book？

高端卡的福利按不同周期重置，当期没用掉就作废：

| 福利 | 额度与周期 |
|---|---|
| Amex Platinum Uber Cash | 每月 $15，12 月 $35 |
| Amex Platinum Resy | 每季度 $100 |
| Hilton Aspire 度假村福利 | 每半年 $200 |
| Sapphire Reserve 旅行福利 | 每个会员年 $300 |
| Global Entry / TSA PreCheck | 每 4 年 $120 |

Coupon Book 记着每项福利的重置日期，显示本期还剩多少、未来 7 天内有哪些到期，并在作废前提醒你。

## 下载安装

1. 下载 [Coupon Book 1.0.0 macOS 版](https://github.com/andyzengmath/coupon-book/releases/download/v1.0.0/Coupon-Book-1.0.0-macOS.zip)，也可以查看[最新版本](https://github.com/andyzengmath/coupon-book/releases/latest)。
2. 解压后把 **Coupon Book** 拖进“应用程序”文件夹。
3. 打开 App。发布版采用 ad hoc 签名，尚未经过 Apple 公证。如果 macOS 提示无法验证，请关闭提示，前往“系统设置 → 隐私与安全性”，在 Coupon Book 旁点“仍要打开”。

## 第一次使用

1. 按 **⌘N**，用英文名、中文名或发卡行搜索卡片，勾选想跟踪的福利。
2. 如果福利按开卡周年重置，请填好**开卡日期**。留空时，App 会按自然年在 1 月 1 日重置。
3. 点“**记录…**”填入已用金额。例如每月 $15 的额度用了 $6，本月就还剩 $9。点“**用完**”可以一次记下本期全部剩余额度。
4. 允许发送通知，默认会在到期前 3 天的上午 9 点收到提醒。

## 截图

### 哪些福利快到期了？

概览按剩余额度排列卡片，列出需要登记的福利和 7 天内到期的额度。点开菜单栏图标，就能把刚用掉的福利标为“用完”。

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/assets/menubar-dark.png">
    <img width="400" alt="菜单栏列出 Uber Cash、DoorDash 等福利的余额、剩余天数和用完按钮。" src="docs/assets/menubar-light.png">
  </picture>
</p>

<details>
<summary><b>查看完整概览</b></summary>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/hero-dark.png">
  <img alt="概览按本期剩余金额排列 6 张卡，另列出需要登记和即将到期的福利。" src="docs/assets/hero-light.png">
</picture>

可以提前 1–30 天提醒，也可以在最后一天再提醒一次。App 只提醒还有余额的福利，把同一天的提醒合并成一条通知。

</details>

### 这个月的券用过了吗？

每项福利都有一排格子，实心表示用完，金色表示用了部分额度，红色表示错过。点格子就能补记当月、当季或当半年的使用情况。比如下图中，11 月的两张 DoorDash 非餐厅券还有一张没用。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/card-dark.png">
  <img alt="Sapphire Reserve 卡片详情，11 月的两张 DoorDash 非餐厅券已使用一张。" src="docs/assets/card-light.png">
</picture>

### 年费赚回来了吗？

演示中的 6 张卡共用了 **$5,198.35** 的福利，扣除 **$3,010** 年费后，净值为 **$2,188.35**。切换年份，可以对比各张卡的回本情况，也可以按月份和类别查看使用记录。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/assets/stats-dark.png">
  <img alt="年度统计汇总净值和错过的额度，并按卡片、月份、类别展示福利使用情况。" src="docs/assets/stats-light.png">
</picture>

## 功能

<details>
<summary><b>展开全部功能和福利周期</b></summary>

| 位置 | 功能 |
|---|---|
| 概览 | 本期可用总额、7 天内到期、当年已使用、年费回本进度；本期福利按“需要登记”“即将到期”和周期分组列出（每项注明所属卡片），可直接“记录…”或“用完”，右键可标记登记状态、隐藏或前往卡片；已用完 / 未开始 / 已结束的福利折叠在最后 |
| 按类别 | 酒店 / 航空 / 旅行 / 餐饮 / 外卖 / 打车出行 / 娱乐订阅 / 购物 / 健身健康 / 会员 / 其他；可开启“只看可用” |
| 年度统计 | 按年份查看福利面值、已使用、错过、年费、净值和回本率；按卡片明细、按类别、每月使用图表；可包含已归档卡片 |
| 我的卡片 | 每张卡的全部福利、月份格子（点格子即可记录）、逐年使用记录；归档、删除、在北美信用卡指南中打开 |
| 添加卡片 | 从福利目录添加（有多种卡面的卡可选款式），或创建自定义卡片 |
| 编辑卡片 | 昵称（如 主卡 / 副卡）、卡号后四位（Amex 可填五位）、年费、开卡日期、卡面、备注；自定义卡片还可修改名称和发卡行 |
| 卡面 | 显示真实卡面（见下文“卡面”）；也可以导入自己的图片，或改用纯色卡面 |
| 编辑福利 | 周期、单位（美元，或 晚 / 张 / 次）、面值、按月覆盖面值（如 Uber 12 月 $35；填 0 表示该月没有额度）、需要登记、有使用条件、适用商家、起止日期、备注；“恢复目录默认”；添加自定义福利；隐藏不需要的福利 |
| 提醒 | 到期前 1–30 天提醒（默认 3 天，含最后一天），时间可调（默认 9:00）；最后一天早上可再提醒一次；只提醒还有余额的福利，同一天的提醒合并成一条；设置里可预览接下来的 8 条提醒 |
| 菜单栏 | 本期可用和 7 天内到期的金额，最快到期的福利可一键“用完”；可在设置中关闭 |
| 数据 | 只存本机 JSON；自动保留上一版备份；导入 / 导出；卡片、福利和使用记录的修改（包括删除和导入）都可以“编辑 › 撤销”，设置的修改不可撤销 |

福利周期：每月、每季度、每半年、每年（自然年）、每会员年（按开卡周年）、每几年一次、一次性。

同一周期内发成几张独立券的福利会拆成几项，分别记录。例如 CSR 每月 2 张 $10 DoorDash 非餐厅券是“DoorDash 非餐厅优惠 #1”“#2”两项；美联航 Quest 每月的 Instacart 是 $10 和 $5 两张券。按季度、半年发放的额度（如希尔顿度假村 $200/半年）本身就是一期一份，不需要拆。

</details>

### 卡面

- 每张目录卡片都有真实卡面图片，大多来自发卡行官网；Chase Freedom、丽思卡尔顿卡来自北美信用卡指南，U.S. Bank Altitude Reserve 来自 WalletHub。丽思卡尔顿卡的图片可能是旧版设计。
- 运通白金卡（经典 / 镜面 / 两款艺术家联名）、金卡和商业金卡（金 / 玫瑰金 / 白金）、商业白金卡（经典 / 镜面）可以在“添加卡片”或“编辑卡片 › 卡面”里选款式。
- 图片在第一次显示时下载，之后从本机缓存读取，不随 App 打包。没联网或下载失败时显示纯色卡面，下次打开 App 会再试。
- 竖版卡面会转成横向显示；透明边会自动裁掉。
- “编辑卡片 › 卡面 › 导入图片…”可以换成自己的图片，例如拍下的实体卡。
- 卡面不对或想刷新时，可以在“设置 › 数据 › 卡面图片”里点“重新下载卡面”。
- 卡面图片的版权归各发卡行和来源网站所有，App 只在本机下载显示，仅供个人使用。

### 界面

- 卡面钱包风格：真实卡面是主角，界面本身尽量安静——浅色外观是瓷白底配白色列表，深色外观是石墨灰；只用一种香槟金标出“还剩多少钱”，没有发光、渐变和毛玻璃。
- 概览顶部是“本期可用”大数字（美分缩小、变灰），旁边是年度已使用和年费回本两项指标；下面一排卡面按本期剩余金额排序，点卡面直接打开那张卡。窗口较窄时两项指标会移到大数字下面。
- 福利列表的每一行最前面是卡面缩略图（卡片详情页里换成灰色的类别图标）；“用完”是实心按钮（浅色外观墨黑、深色外观金色），“记录…”是描边按钮。
- 跟随系统的浅色 / 深色外观；侧栏选中、复选框等系统控件沿用系统强调色。
- 两种外观下所有文字颜色的对比度都在 4.5:1 以上，统计图的类别色对背景在 3:1 以上；状态同时用文字标出（如“已用完”“剩 3 天”），不只靠颜色区分。

### 快捷键

| 快捷键 | 操作 |
|---|---|
| ⌘N | 添加卡片 |
| ⇧⌘E | 导出数据（“导入数据…”也在“文件”菜单） |
| ⌘1 / ⌘2 / ⌘3 | 概览 / 按类别 / 年度统计 |
| ⌘R | 刷新（重新计算本期和提醒） |
| ⌘Z | 撤销 |
| ⌘, | 设置 |

## 内置卡片

目录收录 American Express、Chase、Citi、Capital One、Bank of America、U.S. Bank 和 Bilt 的 40 张卡、180 项福利。数据整理自发卡行官网和[北美信用卡指南](https://www.uscreditcardguide.com/)，截至 **2026 年 12 月 6 日**。你也可以添加自己的卡片和福利。

<details>
<summary><b>查看全部 40 张卡和主要福利</b></summary>

| 发卡行 | 卡片 | 年费 | 福利数 | 部分福利 |
|---|---|---:|---:|---|
| American Express | 运通白金卡 | $895 | 13 | Uber Cash $15/月（12 月 $35）；Resy $100/季；Lodging $300/半年 |
| American Express | 运通金卡 | $325 | 4 | Uber Cash $10/月；餐饮 $10/月；Resy $50/半年 |
| American Express | 运通绿卡 | $150 | 1 | CLEAR Plus $219/年 |
| American Express | 运通商业白金卡 | $895 | 13 | One AP $2,400/年；Amex Travel 机票 $1,200/年；Dell $150/年（满 $5k 再加 $1,000） |
| American Express | 运通商业金卡 | $375 | 4 | ChatGPT Business $300/年；UPS/Grubhub/办公用品 $20/月 |
| American Express | 运通 BCP | $95 | 1 | Disney 流媒体 $10/月 |
| American Express | 运通 BCE | $0 | 1 | Disney 流媒体 $7/月 |
| American Express | 希尔顿 Aspire | $550 | 6 | 希尔顿度假村 $200/半年；机票 $50/季；CLEAR+ $219/年 |
| American Express | 希尔顿 Surpass | $150 | 2 | 希尔顿消费 $50/季；消费 $15k 免费房晚 |
| American Express | 希尔顿商业卡 | $195 | 1 | 希尔顿消费 $60/季 |
| American Express | 万豪 Brilliant | $650 | 4 | 餐厅 $25/月；年度免费房晚 |
| American Express | 达美 Reserve | $650 | 7 | Resy $20/月；网约车 $10/月；Delta Stays $200/年 |
| American Express | 达美白金卡 | $350 | 5 | Resy $10/月；网约车 $10/月；Delta Stays $150/年 |
| American Express | 达美金卡 | $150 | 3 | 网约车 $10/月；Delta Stays $100/年；消费 $10k 机票券 $200 |
| Chase | 蓝宝石 Reserve (CSR) | $795 | 12 | 旅行 $300/会员年；The Edit $500/年；DoorDash（$15 + 2 × $10 非餐厅）/月；Lyft 等月度额度 |
| Chase | 蓝宝石 Preferred (CSP) | $95 | 3 | DoorDash $10/月；Chase Travel 酒店 $100/会员年 |
| Chase | 蓝宝石 Reserve 商业卡 (CSRB) | $795 | 13 | The Edit $500/年（另有额外 $500）；Southwest $500/年；DoorDash（$5 餐厅 + 2 × $10 非餐厅）/月 |
| Chase | Freedom Unlimited (CFU) | $0 | 0 | — |
| Chase | Freedom（旧版，已停发） | $0 | 0 | — |
| Chase | 美联航 Club 卡 | $695 | 9 | Instacart 2 × $10/月；Renowned Hotels $200/会员年；JSX $200/会员年 |
| Chase | 美联航 Quest 卡 | $350 | 11 | TravelBank $200/会员年；Instacart（$10 + $5）/月 |
| Chase | 美联航 Explorer 卡 | $150 | 9 | Instacart $10/月；United Hotels $100/会员年 |
| Chase | 万豪 Boundless 卡 | $95 | 3 | DoorDash $10/月；航空 $50/半年；周年免费房晚 |
| Chase | IHG Premier 卡 | $150 | 7 | DoorDash $10/月；Instacart $10/月 |
| Chase | 凯悦信用卡 | $95 | 3 | DoorDash $10/月；周年免费房晚 |
| Chase | 丽思卡尔顿卡 | $450 | 4 | 航空杂费 $300/年；85k 免房券 |
| Chase | Amazon Prime 卡 | $0 | 0 | — |
| Capital One | Venture X | $395 | 2 | Capital One Travel $300/会员年 |
| Capital One | Venture X 商业卡 | $395 | 2 | Capital One Business Travel $300/会员年 |
| Citi | Strata Elite | $595 | 5 | Citi Travel 酒店 $300/年；Splurge $200/年；Blacklane $100/半年 |
| Citi | Strata Premier | $95 | 1 | 酒店 $100/年 |
| Citi | AA Executive | $695 | 8 | Lyft $15/月；AA Vacations $250/半年；inKind $100/半年 |
| Citi | AA Globe | $350 | 6 | Turo $240/年；Splurge $100/年 |
| Citi | AA Platinum Select | $99 | 3 | 消费 $20k 续卡送 AA 代金券 $125；2027-01-24 起机上消费 $100/年 |
| U.S. Bank | Altitude Reserve | $400 | 2 | 旅行 $325/会员年 |
| Bank of America | 阿拉斯加 Atmos Summit | $395 | 5 | 同伴奖励（25k / 100k） |
| Bank of America | Premium Rewards Elite | $550 | 3 | 航空杂费 $300/年；生活方式 $150/年 |
| Bank of America | Premium Rewards | $95 | 2 | 航空杂费 $100/年 |
| Bank of America | Customized Cash Rewards | $0 | 0 | — |
| Bilt | Bilt Palladium | $495 | 2 | Bilt Travel 酒店 $200/半年；Bilt Cash $200/年 |

不少卡都有 Global Entry / TSA PreCheck $120/4 年，表中省略。福利数为 0 的是纯返现 / 积分卡，没有报销类福利，收录它们是为了能把卡加进来记录年费和备注。完整内容在 App 的“添加卡片”里，或见 `Sources/CouponBookCore/Resources/catalog.json`。

> 福利条款经常变化，App 里的信息仅供参考，**以发卡行条款为准**。每张卡都有“在北美信用卡指南中打开”，方便核对最新信息。

</details>

## 参与项目

发现遗漏的福利或变更的重置日期？欢迎[提交 Issue](https://github.com/andyzengmath/coupon-book/issues/new)，写明卡名并附上发卡行的条款链接。

如果 Coupon Book 帮你在过期前用上了一笔福利，欢迎在 GitHub 上给项目点一颗 **Star**。

## 环境要求

- macOS 14 或更新版本
- Swift 6（只需 Command Line Tools：`xcode-select --install`，不需要 Xcode）

## 常见问题

**会连接我的银行账户吗？**<br>
不会。无需注册账号，也不需要登录或连接网银，每次使用都由你自己记录。

**我的数据存在哪里？**<br>
保存在你 Mac 上的一个 JSON 文件里，位置是 `~/Library/Application Support/CouponBook`。App 唯一的网络请求是下载卡面图片。详见[数据](#数据)。

**macOS 提示无法验证这个 App，怎么办？**<br>
发布版采用 ad hoc 签名，没有经过 Apple 公证，所以 macOS 无法验证开发者。关闭提示后，前往“系统设置 → 隐私与安全性”，在 Coupon Book 旁点“仍要打开”。全部源码都在这个仓库里，也可以[自己编译](#开发与打包)。

**有英文界面吗？**<br>
目前没有，界面是简体中文。卡片和商户名称保留英文，各个控件的含义可以查看英文版 README 里的[界面术语对照](README.md#interface-glossary)。

**免费吗？**<br>
免费。Coupon Book 免费开源，采用 [MIT 许可](LICENSE)。

**支持 Intel Mac 吗？**<br>
支持。1.0.0 版支持 macOS 14 及以上，Apple 芯片和 Intel 都可以运行。

## 开发与打包

| 命令 | 说明 |
|---|---|
| `swift run` | 开发时直接运行。没有 bundle ID，**通知不可用**，设置里会显示“开发版（swift run）” |
| `swift test` | 运行 CouponBookCore 的 72 个测试（周期计算、统计、提醒、目录、存储等） |
| `scripts/build-app.sh` | Release 编译并打包为 `dist/Coupon Book.app`（含图标，ad-hoc 签名） |
| `scripts/build-app.sh --install` | 同上，并复制到 `~/Applications` |
| `scripts/build-app.sh --universal --zip` | 编译 Apple 芯片 + Intel 通用版本，并生成发布用的 `dist/Coupon-Book-<版本>-macOS.zip` |

- 提醒依赖系统通知，必须从访达、程序坞或 `open` 打开打包后的 App。直接运行 `.app/Contents/MacOS/CouponBook` 时，系统会拒绝通知授权。
- 项目放在 iCloud 同步的文件夹（如“文稿”）里时，iCloud 会给 `.app` 加上 Finder 信息，`codesign` 会拒绝签这样的 bundle。所以脚本先在临时文件夹里签名并严格校验，再复制到 `dist/`；发布用的 zip 也直接从临时文件夹打包。`dist/` 里的副本之后可能又被 iCloud 改动、签名失效，日常使用建议用 `--install` 安装到 `~/Applications`。
- App 采用 ad-hoc 签名，没有经过 Apple 公证。Release 里下载的版本第一次打开时需要在“系统设置 › 隐私与安全性”里点“仍要打开”（见“下载安装”）。

## 数据

| 文件 | 说明 |
|---|---|
| `~/Library/Application Support/CouponBook/data.json` | 全部卡片、福利、使用记录和设置。第一次修改后才会创建 |
| `data.json.bak` | 每次保存前的上一版 |
| `data.corrupt-<时间戳>.json` | 数据文件无法解析时，原文件会移到这里，并自动从备份恢复（没有备份就从空白开始） |
| `catalog.json`（可选） | 放在同一文件夹时会替代内置福利目录，重新打开 App 后生效 |
| `CardArt/Cache/` | 下载的卡面图片缓存，可以随时删除，需要时会重新下载 |
| `CardArt/Custom/` | 你导入的卡面图片；没有卡片再用到的图片会在下次打开 App 时自动删除 |

- **导入**会替换全部数据，可以用“编辑 › 撤销”恢复；**导出**是同格式的 JSON 文件，可以用来备份或迁移到另一台 Mac。导出文件不包含你导入的卡面图片（在另一台 Mac 上这些卡会显示纯色卡面），要连图片一起迁移，可以复制整个数据文件夹。
- 如果数据文件无法读取（如权限问题），或已损坏又无法移到一旁，App 会以只读模式运行（顶部会有提示），修改不会保存，避免覆盖原文件。
- 设置环境变量 `COUPONBOOK_DATA_DIR` 可以改用其他数据文件夹，适合测试：

  ```bash
  open --env COUPONBOOK_DATA_DIR=/tmp/couponbook-test "dist/Coupon Book.app"
  ```

### 福利目录更新

从目录添加的卡会记住对应的目录条目。每次打开 App 时会和目录同步：新增的福利自动加上，面值、周期、说明等跟随目录更新。目录里删掉的福利（包括一项拆成几项时被替换的旧福利）如果没有使用记录、备注，也没编辑过，会直接删除；否则保留下来，App 顶部会提示，福利编辑器里也会注明，不需要时可以自己删除。拆分出来的新福利会沿用旧福利的登记状态；旧福利被隐藏的话，新福利也隐藏。

同步不会改动：使用记录、登记状态、隐藏的福利、备注、昵称、尾号、开卡日期、卡面，以及你**编辑过的福利**。想恢复成目录定义，可以在福利编辑器里点“恢复目录默认”。年费只在你没有手动改过时才跟随目录。

更新目录有两种方式：

1. 编辑 `Sources/CouponBookCore/Resources/catalog.json`，然后重新打包。
2. 把同样格式的 `catalog.json` 放进数据文件夹，不用重新编译。它会**整个替代**内置目录（“添加卡片”里只会出现它包含的卡），所以建议先复制内置文件再修改。已添加的卡如果不在新目录里，保持原样。

加载时会校验格式，问题会在 App 顶部提示；文件无法解析时自动改用内置目录。

目录文件格式（以运通白金卡的 Uber Cash 为例）：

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
      "art": [
        {
          "id": "classic",
          "name": "经典款（金属）",
          "url": "https://icm.aexp-static.com/acquisition/card-art/NUS000000363_480x304_straight_noname.png"
        }
      ],
      "sourceURL": "https://www.uscreditcardguide.com/amex-platinum/",
      "credits": [
        {
          "id": "uber-cash",
          "name": "Uber Cash",
          "category": "rideshare",
          "period": "monthly",
          "amount": 15,
          "monthOverrides": { "12": 35 },
          "merchants": ["Uber", "Uber Eats"],
          "enrollmentRequired": true,
          "notes": "每月 $15，12 月 $35，当月不用即作废"
        }
      ]
    }
  ]
}
```

- 卡片必填 `id`、`name`、`issuer`、`annualFee`、`credits`（纯返现卡可以是空数组 `[]`）；福利必填 `id`、`name`、`category`、`period`、`amount`，其余可省略。
- `period`：`monthly`、`quarterly`、`semiannual`、`annual`（自然年）、`cardmemberYear`（会员年）、`multiYear`（同时填 `periodYears` ≥ 2）、`oneTime`。
- `unit`：`usd`（默认）或 `count`（可加 `unitLabel`，如“晚”）。
- `category`：`hotel`、`airline`、`travel`、`dining`、`delivery`、`rideshare`、`entertainment`、`shopping`、`fitness`、`membership`、`other`。
- 其他可选字段：`nameEn`、`conditional`（有使用条件）、`validFrom` / `validUntil`（`yyyy-MM-dd`，含当天）、卡片的 `sourceUpdated`。
- `art`（可选）：卡面图片列表，每项有 `id`、`name`、`url`（https 图片链接）；第一项是默认卡面，有多项时可以在 App 里选款式。没有 `art` 的卡显示 `colorHex` 纯色卡面。
- `replaces`（可选）：把一项福利拆成几项时，在新福利上写被替换的旧福利 id，如 `"replaces": ["instacart"]`。同步时旧福利按上面的规则删除或保留，新福利沿用它的登记和隐藏状态。旧 id 不能仍是这张卡的福利。
- `sourceURL` 需是 https 的 uscreditcardguide.com 链接；`colorHex` 格式为 `#RRGGBB`。
- 完整定义见 `Sources/CouponBookCore/Models.swift`，校验规则见 `Catalog.swift`。

## 项目结构

```
Package.swift
Sources/
  CouponBookCore/            纯逻辑，无 UI，全部有测试
    Models.swift             卡片、福利、使用记录、设置
    Periods.swift            周期计算（月 / 季 / 半年 / 自然年 / 会员年 / 多年 / 一次性）
    Stats.swift              年度统计、年费回本
    Reminders.swift          到期提醒计划
    Catalog.swift            目录加载、校验、从目录建卡、同步
    DataStore.swift          JSON 读写、备份、损坏恢复
    Amount.swift / HexColor.swift
    Resources/catalog.json   内置福利目录
  CouponBook/                SwiftUI App
    CouponBookApp.swift      窗口、菜单栏、命令
    AppModel.swift           状态、保存、撤销、导入导出
    CardArtStore.swift       卡面图片下载、缓存、导入
    NotificationScheduler.swift
    Views/                   概览、按类别、统计、卡片详情、设置、各编辑面板
      Theme.swift            界面风格：钱包配色（浅色 / 深色）、字号、列表底板、按钮、细进度条、卡面阴影
Tests/CouponBookCoreTests/
scripts/
  build-app.sh               打包 .app
  make-icon.swift            生成 App 图标
docs/design.md               设计说明
docs/assets/                 README 用的图标和截图（虚构的演示数据）
```

## 免责声明

信用卡福利条款经常变化，内置目录只为方便记录，不是权威信息，**一切以发卡行条款为准**。每张目录卡片都能“在北美信用卡指南中打开”，方便核对最新信息。

Coupon Book 是独立的个人项目，与 American Express、Chase、Citi、Capital One、Bank of America、U.S. Bank、Bilt 以及北美信用卡指南均无关联，也未获得它们的认可。卡片名称和卡面图片归各自的所有者；App 只在你的 Mac 上下载显示卡面，本仓库不包含任何卡面图片。

## 许可

[MIT](LICENSE) © 2026 AndyZ
