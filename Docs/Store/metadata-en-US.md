# App Store Metadata — en-US (iOS / iPadOS platform tab)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Adds Ask About Your Money (Pro; AI named only as "with Apple Intelligence it understands more ways of asking" — it works without it, and every figure comes from the ledger), Assign Money, Log Expense in Shortcuts, bank-statement import and multi-currency totals. No Apple Pay or Wallet wording ("tap to pay"); the Wallet import still ships dark. Lines trimmed to fit: the duplicate privacy sentence after PRIVATE BY DESIGN, and YOURS TO SHAPE folded into one line.

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, Live Activities, the interactive widget, Watch voice entry, multi-page scanning, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark).

Paste-ready per field. Written against the feature set shipping in **1.8.0** and
verified feature-by-feature against `develop` rather than copied from release
plans.

`metadata-mac-en-US.md` is the macOS tab of the same App Store record; the two
must differ, because the Mac build ships no Watch app and no widgets.

**Binding constraints:** price tier stays Free but the app offers in-app
purchases from 1.7.0 (DEC-013/014/015); Vittora Pro may now be described.
The "no ads, no trackers, no accounts, no data selling" claims remain true
and must be kept.

Previously refreshed 2026-07-30 for 1.5.0.

---

## App Name (30 max — 25, unchanged)

```
Vittora: Personal Finance
```

## Subtitle (30 max — 29)

```
Private money, every device
```

## Promotional Text (170 max — 157)

```
New in 1.9.0: import bank statements as PDF or Excel, split group costs across currencies, and use Vittora on Apple Vision Pro. Still no bank linking or ads.
```

## Description (4000 max — 3995)

```
Vittora is the personal finance app that never asks for your bank password.

No bank linking, and no third-party aggregators reading your statements. You enter what you spend, and everything stays in your private iCloud — encrypted, synced across iPhone, iPad, Apple Watch, Mac and Apple Vision Pro, and fully usable offline.

TRACK EVERY DOLLAR
• Log expenses, income and transfers in seconds
• Category suggestions that learn from your own history, on your device
• Categories with sub-categories, payees, accounts and payment methods
• Import bank statements (PDF, Excel, OFX, QFX, QIF or CSV) and exports from other budgeting apps
• Accounts in more than one currency, added up in your main currency
• Scan receipts and multi-page documents, and export CSV anytime

ASK ABOUT YOUR MONEY
• Ask in your own words: "how much did I spend on dining last month?"
• Every figure comes from your own records; with Apple Intelligence it understands more ways of asking

ON YOUR WRIST, HOME SCREEN AND DYNAMIC ISLAND
• Apple Watch: log an expense with the Digital Crown, or just say "500 for groceries"
• An interactive widget logs a preset expense without opening the app
• Live Activities: a running total while you shop, and a countdown to your next bill
• Home Screen, Lock Screen, StandBy and Smart Stack widgets; amounts hidden while locked
• Log Expense in Shortcuts: Siri, the Action button, tap-to-pay automations or a bank's payment alert
• Spotlight, Handoff and full keyboard navigation on iPad and Mac

BUDGETS THAT KEEP UP
• Weekly, monthly, quarterly or yearly budgets per category
• Warnings before you overspend, not after
• Assign Money gives this month's income a job, category by category; unspent money rolls over
• Household sharing through iCloud: shared budgets, spending by member, and control over who can edit

SAVINGS GOALS AND SINKING FUNDS
• Set a target and watch the progress ring fill
• Goals can share one account; Vittora warns when they claim more than it holds

REPORTS THAT EXPLAIN YOUR MONEY
• Financial health score, and a spending outlook with what-if scenarios
• Net worth over time, cash-flow forecast and an annual summary
• A plain-language month summary by Apple Intelligence, on supported devices
• Unusual-spending alerts and budget suggestions from your own records
• Category breakdown, 50/30/20, emergency fund, subscription audit, custom reports and PDF export

YOUR YEAR IN REVIEW
• Total spent, top categories, biggest month and milestones, shared as an image with amounts hidden by default

TAX ESTIMATES FOR FIVE COUNTRIES
• United States, United Kingdom, Canada, Australia and India
• 401(k), IRA and HSA headroom; educational estimates, calculated on your device

SPLIT & SETTLE
• Track money lent or borrowed, and split group expenses to see who owes whom

RECURRING, HANDLED
• Salary, rent, subscriptions: set them once and Vittora logs them on schedule, with reminders

YOURS TO SHAPE
• English, Spanish and Hindi, a true-black OLED theme, accent colors, and VoiceOver and Dynamic Type throughout

PRIVATE BY DESIGN
• Works fully offline; sync is optional and goes only through your personal iCloud
• Face ID / Touch ID app lock
• No ads, no trackers, no analytics sold to anyone
• In-app support shows you the whole diagnostic summary first; it never includes amounts, notes or payees
• Delete all your data at any time

Vittora is free to use, on every device.

Your records, your splits, household sharing, iCloud sync and CSV export stay free, always. Vittora Pro is an optional upgrade that unlocks Ask About Your Money and the forward-looking analysis: tax estimates and regime comparison, health score, spending outlook, cash-flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export, and unlimited receipt scanning. Without Pro you get five scans a month, and everything you created stays yours.

Vittora Pro is available monthly, yearly with a 7-day free trial, or as a one-time Lifetime purchase.
```

## Keywords (100 max — 96; revised for 1.8.1)

Revised 2026-10-12 so each custom product page has its own keyword to claim (App Store Connect only lets a page pick from this field). Dropped: personal finance (in the app name), budget planner and receipts. Which page takes which keyword: Docs/Store/CUSTOM_PRODUCT_PAGES.md.

```
budget,expense tracker,money manager,spending,savings,shared budget,no bank login,tax calculator
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the English section of `WHATS_NEW_1.9.0.md`.

---

## Notes for whoever publishes this

- **The Mac tab lives in `metadata-mac-en-US.md`** and deliberately drops the
  Watch app, widgets and camera receipt scanning — `VittoraWidgets` and
  `VittoraWatch` exclude `macosx`, and `ReceiptScannerView` gates VisionKit
  behind `#if os(iOS)`. Handoff, Spotlight, Siri/Shortcuts, keyboard navigation,
  every report and Year in Review do ship on Mac and stay.
- **`metadata-en-IN.md` has had the same refresh**, keeping its India tax framing
  and adding the compliance tips shipped in 1.4.0.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): iphone-69, iphone-65, ipad-13, watch. Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
- The support bullet deliberately describes the diagnostic payload's privacy in
  the listing. It is a genuine differentiator and it is literally true — the
  payload is counts-only and shown in full before sending.
