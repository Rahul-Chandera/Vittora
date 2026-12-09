# App Store Metadata — en-IN (India storefront)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Same additions as en-US (Ask About Your Money, Assign Money, Log Expense in Shortcuts, bank-statement import, multi-currency), plus the filing pack for your CA in the India tax section and UPI narration tidying in the import line. Existing lines tightened to fit.

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, Live Activities, the interactive widget, Watch voice entry, multi-page scanning, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark).

Paste-ready per field. India uses **en-GB** as its base English variant, so
spelling here is en-GB (organise, colour, personalise) — verify the localization
slot in App Store Connect before pasting.

Price tier stays Free but the app offers in-app purchases from 1.7.0
(DEC-013/014/015); Vittora Pro may now be described. The "no ads, no
trackers, no accounts, no data selling" claims remain true and must be kept.
INR examples and regime language per DEC-010 D5.

**Verified against `develop`:** the compliance tip engine
(`IndiaComplianceTipEngine.swift`) really does cover Section 269ST, Section
40A(3), SFT cash-deposit reporting, the GST registration threshold and Section
194-IB TDS on rent. The India tax estimator really does model 80C, 80CCD (NPS),
80D including parents and senior rates, HRA, the standard deduction, cess and
surcharge. Hindi and Spanish are both in `knownRegions`.

Last refreshed 2026-07-30, replacing text that had described v1.0 and mentioned
neither Hindi nor the India compliance tips — the two strongest India-specific
reasons to download.

---

## App Name (30 max — 25, unchanged)

```
Vittora: Personal Finance
```

## Subtitle (30 max — 29, unchanged — still the sharpest framing for India)

```
Budgets, tax & daily spending
```

## Promotional Text (170 max — 146)

```
New in 1.9.0: PDF and Excel statement import, GST paid on business expenses by quarter, and Vittora on Apple Vision Pro. No bank linking, no OTPs.
```

## Description (4000 max — 3991)

```
Vittora is the personal finance app that never asks for your bank password or OTP.

No bank linking. No account aggregators reading your statements. You enter what you spend, and everything stays in your private iCloud — encrypted, synced across iPhone, iPad, Apple Watch, Mac and Apple Vision Pro, and fully usable offline.

अब हिंदी में — Vittora is fully available in Hindi.

TRACK EVERY RUPEE
• Log expenses, income and transfers in seconds — UPI, card or cash
• Categories and sub-categories, suggested from your own history on your device
• Import bank statements (PDF, Excel, OFX, QIF or CSV), with long UPI narrations cut to the payee
• Accounts in more than one currency, added up in your main currency
• Scan receipts and multi-page documents, and export CSV any time

ASK ABOUT YOUR MONEY
• Ask in your own words: "how much did I spend on dining last month?"
• Every figure comes from your own records; with Apple Intelligence it understands more ways of asking

ON YOUR WRIST, HOME SCREEN AND DYNAMIC ISLAND
• Apple Watch: log an expense with the Digital Crown, or just say "500 for groceries"
• Live Activities: a running total while you shop, and a countdown to your next bill
• Home Screen, Lock Screen and StandBy widgets, one that logs a preset expense; amounts hidden while locked
• Log Expense in Shortcuts: Siri, the Action button, tap-to-pay automations or a bank or UPI payment alert

INDIA TAX, WORKED OUT FOR YOU
• Old regime vs new regime, side by side, with FY 2026-27 rules (also US, UK, Canada and Australia)
• 80C, NPS under 80CCD(1B) and (2), 80D with parents and senior rates, HRA, standard deduction, cess and surcharge with marginal relief
• A filing pack for your CA: one PDF of the year's income, declared deductions, supporting spending and the regime comparison
• Heads-ups on cash limits (269ST, 40A(3)), reported cash deposits, the GST threshold and TDS on rent (194-IB). Informational only; Vittora does not file anything or give tax advice

BUDGETS THAT KEEP UP
• Weekly, monthly, quarterly or yearly budgets per category
• Warnings before you overspend
• Assign Money gives this month's income a job, category by category; unspent money rolls over
• Household sharing with family or flatmates through iCloud, by member, with control over who can edit

SAVINGS GOALS AND SINKING FUNDS
• Set targets, watch the progress ring fill, and let several goals share one account

REPORTS THAT EXPLAIN YOUR MONEY
• Financial health score, and a spending outlook with what-if scenarios
• Net worth over time, cash flow forecast and an annual summary
• A plain-language month summary by Apple Intelligence, on supported devices
• Unusual-spending alerts and budget suggestions from your own records
• Category breakdown, 50/30/20, emergency fund, subscription audit, custom reports and PDF export

YOUR YEAR IN REVIEW
• Total spent, top categories, biggest month and milestones, shared as an image with amounts hidden by default

SPLIT & SETTLE
• Track money lent and borrowed, and split group expenses with friends and flatmates

RECURRING, HANDLED
• Salary, rent, subscriptions — set once, logged on schedule, with reminders and quiet hours

PRIVATE BY DESIGN
• Sync is optional and goes only through your personal iCloud
• Face ID / Touch ID app lock
• No ads, no trackers, no analytics resold to anyone
• Delete all your data at any time

Vittora is free to use, on every device.

Your records, your splits, household sharing, iCloud sync and CSV export stay free, always. Vittora Pro is an optional upgrade that unlocks Ask About Your Money and the forward-looking analysis: tax estimates, regime comparison and the CA filing pack, health score, spending outlook, cash flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export, and unlimited receipt scanning. Without Pro you get five scans a month; everything you created stays yours.

Pro comes monthly, yearly with a 7-day free trial, or as a one-time Lifetime purchase.
```

## Keywords (100 max — 95; revised for 1.8.1)

Revised 2026-10-12 so each custom product page has its own keyword to claim (App Store Connect only lets a page pick from this field). Dropped: spending (in the subtitle) and personal finance (in the app name). Which page takes which keyword: Docs/Store/CUSTOM_PRODUCT_PAGES.md.

```
budget,expense tracker,money manager,savings,tax,regime,80C,UPI,GST,shared budget,no bank login
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the English section of `WHATS_NEW_1.9.0.md`.

## Category / Age Rating (unchanged)

- Primary: Finance, Secondary: Productivity
- 4+

---

## Notes for whoever publishes this

- **The compliance-tip section is the single most valuable addition here** and
  nothing comparable exists in competing India expense trackers. It is also the
  section most likely to draw App Review attention, which is why the second
  bullet states plainly that Vittora files nothing and gives no tax advice. Do
  not trim that disclaimer to save characters.
- **The Devanagari line is deliberate** — one short sentence, immediately after
  the privacy hook, where a Hindi-speaking browser will see it without scrolling.
  It is a single line so the listing stays readable for English-first users.
  Remove it if App Store Connect flags mixed-script Description content, which it
  has not historically.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): iphone-69-in / iphone-65-in / ipad-13-in / watch-in (English, $) or the -hi sets (Hindi, ₹). Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
- "Top payees" replaces en-US's "top merchants" — payee is the term the app uses
  in English throughout, and merchant reads as US retail.
