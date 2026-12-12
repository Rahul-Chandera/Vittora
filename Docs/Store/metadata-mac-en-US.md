# App Store Metadata — macOS platform tab (en-US)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Adds Ask About Your Money (Pro; AI named only as "with Apple Intelligence on supported Macs it understands more ways of asking"), Assign Money, bank-statement import, multi-currency totals and the Log Expense action in Shortcuts. Mac wording only: no Action button, tap-to-pay automations or message alerts (iPhone triggers). All four ship on Mac: their `#if os(iOS)` blocks are navigation-bar and keyboard tweaks only, and `TransactionCSVImportView` has a macOS file-picker branch. Lines trimmed to fit, as on the iOS tab.

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark). **Mac:** Live Activities, the interactive widget, Watch voice entry and multi-page scanning are iOS-only and are not claimed. **Corrected 2026-10-10:** the copy no longer says household invitations are accepted only on iPhone or iPad. That was wrong: `HouseholdShareAcceptance.swift` has a macOS branch (`NSApplicationDelegate`) since #290, and the Mac build carries `CKSharingSupported` and the CloudKit entitlement.

Vittora is one App Store record (`id6762046016`) with a **separate metadata tab
per platform**. This file is the macOS tab. `metadata-en-US.md` is the
iOS/iPadOS tab. They must differ, because the Mac build genuinely ships less.

**Verified against `project.pbxproj`, not assumed:**

| Target | Platforms | On Mac? |
|---|---|---|
| `Vittora` | `iphoneos iphonesimulator macosx` | yes |
| `VittoraWidgets` | `iphoneos iphonesimulator` | **no** |
| `VittoraWatch` | `watchos watchsimulator` | **no** |
| `VittoraWatchWidgets` | `watchos watchsimulator` | **no** |

So the Mac copy must **not** claim: the Apple Watch app, complications, Smart
Stack, Home Screen / Lock Screen / StandBy widgets, or camera receipt scanning
(`ReceiptScannerView` gates `VisionKit` behind `#if os(iOS)`; Mac gets a
file-import fallback instead).

It **may** claim, all confirmed present and unguarded on macOS: Siri /
Shortcuts (`Vittora/App/Intents/`, main target), Handoff
(`Vittora/App/AppHandoff.swift`, main target), Spotlight (guarded by
`canImport(CoreSpotlight)`, which succeeds on macOS), PDF export
(`ReportPDFShareLink` has a real `#if os(macOS)` branch), every report, Year in
Review, and full keyboard navigation.

Price tier stays Free but the app offers in-app purchases from 1.7.0
(DEC-013/014/015); Vittora Pro may now be described. The "no ads, no
trackers, no accounts, no data selling" claims remain true and must be kept.

---

## App Name (30 max — 25, same record as iOS)

```
Vittora: Personal Finance
```

## Subtitle (30 max — 25)

```
Private money on your Mac
```

## Promotional Text (170 max — 163)

```
New in 1.9.0 on your Mac: import bank statements as PDF or Excel, and split group costs across currencies. Vittora is now on Apple Vision Pro too. No bank linking.
```

## Description (4000 max — 3976)

```
Vittora is the personal finance app that never asks for your bank password.

No bank linking, and no third-party aggregators reading your statements. You enter what you spend, and everything stays in your private iCloud — encrypted, synced with your iPhone and iPad, and fully usable offline.

BUILT FOR THE MAC
• Full keyboard navigation — move through every screen and form without touching the mouse
• A real Mac window, sized the way you want it, not a stretched phone app
• Touch ID or your password to unlock the app
• Attach receipts and documents from Finder

TRACK EVERY DOLLAR
• Log expenses, income and transfers in seconds
• Category suggestions that learn from your own history, on your Mac
• Categories with sub-categories, payees, accounts and payment methods
• Import bank statements (PDF, Excel, OFX, QFX, QIF or CSV) and exports from other budgeting apps
• Accounts in more than one currency, added up in your main currency
• Search your full history instantly, and export CSV anytime

ASK ABOUT YOUR MONEY
• Ask in your own words: "how much did I spend on dining last month?"
• Every figure comes from your own records; with Apple Intelligence on supported Macs it understands more ways of asking

CONTINUE ANYWHERE
• Handoff — start a transaction on iPhone and finish it on your Mac
• Find any transaction through Spotlight
• Log Expense in Shortcuts, and ask Siri what you've spent

BUDGETS THAT KEEP UP
• Weekly, monthly, quarterly or yearly budgets per category
• Color-coded warnings before you overspend, not after
• Assign Money gives this month's income a job, category by category; unspent money rolls over
• Household sharing through iCloud: shared budgets, spending by member, and control over who can edit

SAVINGS GOALS AND SINKING FUNDS
• Set a target, track contributions, watch the progress ring fill
• Goals can share one account; Vittora warns when they claim more than it holds

REPORTS THAT EXPLAIN YOUR MONEY
• Financial health score, and a spending outlook with what-if scenarios
• Net worth over time, cash-flow forecast and an annual summary
• A plain-language month summary by Apple Intelligence, on supported Macs
• Unusual-spending alerts and budget suggestions from your own records
• Category breakdown, 50/30/20, emergency fund, subscription audit, custom reports and PDF export

YOUR YEAR IN REVIEW
• Total spent, top categories, biggest month, top merchants and milestones, shared as an image with amounts hidden by default

TAX ESTIMATES FOR FIVE COUNTRIES
• United States, United Kingdom, Canada, Australia and India
• 401(k), IRA and HSA headroom; educational estimates, calculated on your Mac

SPLIT & SETTLE
• Track money lent or borrowed, and split group expenses to see who owes whom

RECURRING, HANDLED
• Salary, rent, subscriptions: set them once and Vittora logs them on schedule, with reminders

YOURS TO SHAPE
• English, Spanish and Hindi, a true-black theme, accent colors, and VoiceOver and Dynamic Type throughout

PRIVATE BY DESIGN
• Works fully offline; sync is optional and goes only through your personal iCloud
• No ads, no trackers, no analytics sold to anyone
• In-app support shows you the whole diagnostic summary first; it never includes amounts, notes or payees
• Delete all your data at any time, on your terms

Vittora is free to use, on every device.

Your records, your splits, household sharing, iCloud sync and CSV export stay free, always. Vittora Pro is an optional upgrade that unlocks Ask About Your Money and the forward-looking analysis: tax estimates and regime comparison, health score, spending outlook, cash-flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export, and unlimited receipt scanning. Without Pro you get five scans a month, and everything you created stays yours.

Vittora Pro is available monthly, yearly with a 7-day free trial, or as a one-time Lifetime purchase.

Also available for iPhone, iPad, Apple Watch and Apple Vision Pro.
```

## Keywords (100 max — 94)

```
budget,expense tracker,money manager,spending,savings,personal finance,budget planner,receipts
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the English Mac section of `WHATS_NEW_1.9.0.md`.

---

## Notes for whoever publishes this

- **The closing line does the cross-sell.** Naming iPhone, iPad and Apple Watch
  at the end recovers the Watch story without claiming it runs on the Mac — this
  is a universal purchase, so a Mac buyer already owns the iOS app.
- **"A real Mac window" is a soft claim** and the only line here not tied to a
  specific code path. It is defensible (this is a native SwiftUI build, not Mac
  Catalyst) but trim it if you want the listing to be purely factual.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): mac. Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
- Touch ID wording says "or your password" deliberately: plenty of Macs have no
  Touch ID sensor, and `LocalAuthentication` falls back to the password there.
