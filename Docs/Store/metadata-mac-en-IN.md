# App Store Metadata — macOS platform tab, en-IN (India storefront)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Same additions as the Mac en-US tab, plus the CA filing pack and UPI narration tidying, as on the iOS en-IN tab. No Action button, tap-to-pay or payment-alert triggers (iPhone only).

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark). **Mac:** Live Activities, the interactive widget, Watch voice entry and multi-page scanning are iOS-only and are not claimed. **Corrected 2026-10-10:** the copy no longer says household invitations are accepted only on iPhone or iPad. That was wrong: `HouseholdShareAcceptance.swift` has a macOS branch (`NSApplicationDelegate`) since #290, and the Mac build carries `CKSharingSupported` and the CloudKit entitlement.

The macOS tab for the India storefront. `metadata-mac-en-US.md` is the same tab
for en-US; `metadata-en-IN.md` is the **iOS/iPadOS** tab for India. All three
are separate fields in App Store Connect.

India uses **en-GB** as its base English variant, so spelling here is en-GB
(organise, colour, personalise) — matching `metadata-en-IN.md`.

Price tier stays Free but the app offers in-app purchases from 1.7.0
(DEC-013/014/015); Vittora Pro may now be described. The "no ads, no
trackers, no accounts, no data selling" claims remain true and must be kept.

**What the Mac build must NOT claim** (same target audit as
`metadata-mac-en-US.md`, re-verified against `project.pbxproj`): the Apple Watch
app, complications, Smart Stack, Home Screen / Lock Screen / StandBy widgets, or
camera receipt scanning — `ReceiptScannerView` gates `VisionKit` behind
`#if os(iOS)` and the Mac gets a file-import fallback instead.

**What it may claim, verified present and unguarded on macOS:** the India tax
estimator and compliance tips (`IndiaComplianceTipEngine.swift` and the Tax
feature are in the main target; their only `#if os(iOS)` blocks are
`navigationBarTitleDisplayMode` and `keyboardType`, both cosmetic), Siri /
Shortcuts, Handoff, Spotlight, PDF export, every report, Year in Review, and
full keyboard navigation.

---

## App Name (30 max — 25, same record as iOS)

```
Vittora: Personal Finance
```

## Subtitle (30 max — 30)

```
Budgets, tax & spending on Mac
```

## Promotional Text (170 max — 160)

```
New in 1.9.0 on your Mac: PDF and Excel statement import, and GST paid on business expenses by quarter. Vittora is now on Apple Vision Pro too. No bank linking.
```

## Description (4000 max — 3997)

```
Vittora is the personal finance app that never asks for your bank password or OTP.

No bank linking. No account aggregators reading your statements. You enter what you spend, and everything stays in your private iCloud — encrypted, synced with your iPhone and iPad, and fully usable offline.

अब हिंदी में — Vittora is fully available in Hindi.

BUILT FOR THE MAC
• Full keyboard navigation — move through every screen and form without touching the mouse
• A real Mac window, sized the way you want it, not a stretched phone app
• Touch ID or your password to unlock the app, and receipts attached from Finder

TRACK EVERY RUPEE
• Log expenses, income and transfers in seconds — UPI, card or cash
• Categories and sub-categories, suggested from your own history on your Mac
• Import bank statements (PDF, Excel, OFX, QIF or CSV), with long UPI narrations cut to the payee
• Accounts in more than one currency, added up in your main currency
• Search your full history and export CSV any time

ASK ABOUT YOUR MONEY
• Ask in your own words: "how much did I spend on dining last month?"
• Every figure comes from your own records; with Apple Intelligence on supported Macs it understands more ways of asking

INDIA TAX, WORKED OUT FOR YOU
• Old regime vs new regime, side by side, with FY 2026-27 rules (also US, UK, Canada and Australia)
• 80C, NPS under 80CCD(1B) and (2), 80D with parents and senior rates, HRA, standard deduction, cess and surcharge with marginal relief
• A filing pack for your CA: one PDF of the year's income, declared deductions, supporting spending and the regime comparison
• Heads-ups on cash limits (269ST, 40A(3)), reported cash deposits, the GST threshold and TDS on rent (194-IB). Informational only; Vittora does not file anything or give tax advice

BUDGETS THAT KEEP UP
• Weekly, monthly, quarterly or yearly budgets per category
• Colour-coded warnings before you overspend, not after
• Assign Money gives this month's income a job, category by category; unspent money rolls over
• Household sharing with family or flatmates through iCloud, by member, with control over who can edit

SAVINGS GOALS AND SINKING FUNDS
• Set targets, watch the progress ring fill, and let several goals share one account

REPORTS THAT EXPLAIN YOUR MONEY
• Financial health score, and a spending outlook with what-if scenarios
• Net worth over time, cash flow forecast and an annual summary
• A plain-language month summary by Apple Intelligence, on supported Macs
• Unusual-spending alerts and budget suggestions from your own records
• Category breakdown, 50/30/20, emergency fund, subscription audit, custom reports and PDF export

YOUR YEAR IN REVIEW
• Total spent, top categories, biggest month, top payees and milestones, shared as an image with amounts hidden by default

CONTINUE ANYWHERE
• Handoff from iPhone, Spotlight search, Siri for what you've spent, and Log Expense in Shortcuts

SPLIT & SETTLE
• Track money lent and borrowed, and split group expenses with friends and flatmates

RECURRING, HANDLED
• Salary, rent, subscriptions — set once, logged on schedule, with reminders and quiet hours

PRIVATE BY DESIGN
• Works fully offline; sync is optional and goes only through your personal iCloud
• No ads, no trackers, no analytics sold to anyone
• Delete all your data at any time

Vittora is free to use, on every device.

Your records, your splits, household sharing, iCloud sync and CSV export stay free, always. Vittora Pro is an optional upgrade that unlocks Ask About Your Money and the forward-looking analysis: tax estimates, regime comparison and the CA filing pack, health score, spending outlook, cash flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export, and unlimited receipt scanning. Without Pro you get five scans a month; everything you created stays yours.

Pro comes monthly, yearly with a 7-day free trial, or as a one-time Lifetime purchase.

Also available for iPhone, iPad, Apple Watch and Apple Vision Pro.
```

## Keywords (100 max)

```
budget,expense tracker,money manager,spending,savings,personal finance,tax,80c,income tax,receipts
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the English Mac section of `WHATS_NEW_1.9.0.md`.

---

## Notes for whoever publishes this

- **The India tax content is the reason this file exists.** The generic
  `metadata-mac-en-US.md` has none of it, and the tax estimator plus compliance
  tips are the strongest India-specific reason to download on any platform.
- **The closing line does the cross-sell.** Naming iPhone, iPad and Apple Watch
  recovers the Watch story without claiming it runs on the Mac — this is a
  universal purchase, so a Mac buyer already owns the iOS app.
- Touch ID wording says "or your password" deliberately: plenty of Macs have no
  Touch ID sensor, and `LocalAuthentication` falls back to the password there.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): mac-in (English, $) or mac-hi (Hindi, ₹). Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
