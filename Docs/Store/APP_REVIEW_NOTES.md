# App Review Information — Notes field (Guideline 2.1 response)

> **Before submitting, check which build you are submitting.** Everything below
> describing Vittora Pro and in-app purchases applies **only to a build where
> `MonetizationConfiguration.isStoreKitEnabled` is `true`**
> (`Vittora/Core/Monetization/MonetizationConfiguration.swift`). While that flag
> is `false` the shipped binary has no paywall and no purchase flow, and the
> in-app-purchase paragraphs here must be removed before the notes are pasted
> into App Store Connect. Check the flag in the tagged release commit, not in
> `develop`.

Paste into **App Store Connect → App Review Information → Notes** for both
the iOS and macOS submissions (same underlying app, same answers — only
item 2 below differs per platform). Apple's request had 7 items; items are
numbered to match.

The Notes field has a **4000-character limit**. Use the paste-ready
compressed version at the bottom of this doc (§ Paste-ready version,
~3,530 characters) — the expanded sections above it are for editing only
and run over the limit combined.

---

## 1. Screen recording

*(Capture this yourself on a physical device — see the shot lists below, not
paste-able text.)*

**Record separately per platform, not once for both.** iOS and macOS are
separate submissions in App Store Connect, each with its own Review
Information/attachment slot — a reviewer evaluating the Mac binary only
sees what's attached to that submission. The Mac UI is also a genuinely
different shell (`SidebarNavigation` + `HSplitView` panes, not a tab bar),
so an iPhone recording doesn't stand in for it.

Vittora has no account registration/login, offers in-app purchases (the
app is free to download; Vittora Pro is sold as an auto-renewing
subscription — annual with a 7-day free trial, or monthly — or a one-time
lifetime purchase; restoring purchases is available from the paywall), no
user-generated content shared with other users, and no runtime permission
prompts other than the three listed in item 5. So each recording only needs
to cover the core flow:

### iOS/iPadOS recording

1. Launch the app (fresh install or existing data — either is fine, no
   login screen will appear).
2. If this is a fresh install: complete onboarding (enter a name, pick a
   currency) — this is stored locally only, not an account.
3. Dashboard: show the spending/income/budget overview.
4. Add a transaction via Quick Actions (Expense or Income) — show the
   category picker.
5. Transactions list: show search/filter.
6. Budgets: open a budget, show spent/remaining.
7. Savings goals: open a goal, show progress.
8. Reports: open Category Breakdown or Monthly Overview.
9. Settings → Currency (show the picker) and Settings → App Lock (show the
   Face ID/Touch ID toggle — this is where the Face ID prompt in item 1's
   checklist applies).
10. Add Transaction → attach receipt → camera opens (VisionKit document
    scanner) — this is where the camera prompt applies.

### macOS recording

Same flow, adapted for the Mac shell — **skip the camera step**: receipt
scanning is gated `#if os(iOS)` in `ReceiptScannerView.swift` and doesn't
exist on Mac at all.

1. Launch → Dashboard (sidebar navigation visible).
2. Add a transaction via Quick Actions.
3. Transactions → click a row, show the split-view detail pane populate.
4. Budgets → open one, show spent/remaining.
5. Savings goal → show progress.
6. Reports → Category Breakdown.
7. Settings → Currency picker.
8. Settings → App Lock toggle (Touch ID prompt if this Mac has one paired;
   otherwise just showing the toggle is fine).
9. Payees → Import from Contacts (this feature does work on Mac, unlike
   the camera scan) — this is where the Contacts prompt applies.

No account deletion flow to show beyond Settings → Data → Delete All Data,
which is worth including on either platform since it's a distinctive
privacy feature.

---

## 2. Devices and OS tested on

*(Fill in with your actual hardware — template below. Apple wants physical
devices, not only Simulator.)*

**iOS/iPadOS submission**, e.g.:
- iPhone 17 Pro Max, iOS 26.x (physical device)
- iPad Pro 13" (M5), iPadOS 26.x (physical device)
- [add any other physical devices you tested on]

**macOS submission**, e.g.:
- MacBook Pro / Mac mini / iMac [model], macOS 26.x (Apple Silicon)

If your only physical-device testing was on a subset of these and the rest
was Simulator, list the physical devices you actually have and note that
additional configurations were verified via Xcode Simulator.

---

## 3. App purpose and target audience

Vittora is a personal finance tracking app for iPhone, iPad, and Mac. It
helps individuals and households track income and expenses, manage
category budgets, save toward goals, split shared expenses, track informal
debts (money lent or borrowed between individuals), and get a lightweight
income-tax estimate (U.S. federal or India old-vs-new-regime, depending on
the user's region).

The target audience is salaried individuals, freelancers, and households in
the U.S. and India who want manual, privacy-first expense tracking without
linking a bank account or handing financial data to a third-party
aggregator. The problem it solves: most finance apps require bank-account
linking through a data aggregator (Plaid-style) or upload data to a vendor
cloud; Vittora works fully offline with data stored on-device and,
optionally, synced only through the user's own private iCloud account —
never through any server we operate.

---

## 4. Setup and access instructions

**No login, no account, no demo credentials are needed or exist.** Vittora
has no user accounts, no sign-up, and no authentication server. On first
launch, the user completes a short local onboarding (enter a display name,
choose a currency) and lands directly in the app with an empty state.

To see the app populated rather than empty, add a few transactions using
the "+" Quick Action on the Dashboard (Expense/Income/Transfer), or create
a Budget/Savings Goal from their respective tabs — all data entry is
immediate, no setup wizard or external file required.

The only optional gate is App Lock (Face ID/Touch ID), which is **off by
default** — reviewers will not be blocked by it unless they explicitly
enable it in Settings.

### In-app purchases

**Only include this subsection when `MonetizationConfiguration.isStoreKitEnabled` is `true` in the submitted build** — see the caveat at the top of this file.

Vittora Pro unlocks: full tax planning and regime comparison, custom reports
with PDF export, cash flow forecast, subscription audit, 50/30/20 report,
emergency fund tracker, and unlimited receipt scanning. What stays free:
iCloud sync, unlimited transactions, expense splitting, Year in Review,
budgets, dashboard, payee analytics, the general CSV export, and the tax
profile form itself. No existing user loses access to data they already
created. The paywall carries the full auto-renew disclosure plus Terms and
Privacy links and a Restore Purchases button.

---

## 5. External services, tools, or platforms

Vittora uses **only first-party Apple frameworks** — no third-party SDKs,
analytics, ad networks, or backend servers of any kind:

- **iCloud (CloudKit)** — optional private-database sync between a user's
  own devices, via `NSPersistentCloudKitContainer`. Off by default from the
  app's perspective in the sense that it syncs only the signed-in user's
  own iCloud account; never a server we control.
- **VisionKit** (`VNDocumentCameraViewController`) — on-device document
  scanning for attaching a receipt photo to a transaction. No image or
  extracted text is sent anywhere; it stays in the local transaction
  record (and the user's iCloud, if sync is enabled).
- **Contacts framework** — optional, user-initiated import of an existing
  contact's name/photo to label a Payee or Debt record. Nothing is sent to
  us; contact data is copied locally into that Payee/Debt entity.
- **LocalAuthentication (Face ID / Touch ID)** — optional App Lock; the app
  only receives a pass/fail result from the OS, never biometric data.

No third-party payment processor is integrated. All purchases go through
Apple's StoreKit 2; Vittora operates no server and performs no server-side
receipt validation. The entitlement is stored on the device only, so no
purchase data is transmitted to us. Restoring purchases is available from
the paywall. No data providers, and no AI/ML services beyond Apple's
on-device VisionKit — no data is sent to any external AI service.

---

## 6. Regional differences

Vittora functions identically across all regions for its core features
(transactions, budgets, savings, debts, splits, sync, App Lock). The only
region-aware behavior:

- **Currency**: the user picks a currency in Settings (USD, INR, EUR, GBP,
  JPY, CAD, AUD, SGD, AED); this only changes formatting/symbols, not
  feature availability.
- **Tax Estimator**: shows a U.S. federal estimate (filing status, standard
  deduction, 401(k)/IRA headroom) or an India old-vs-new-regime comparison,
  depending on which the user selects in their tax profile — both are
  available to any user regardless of App Store storefront; nothing is
  geofenced.

No other content, pricing, or feature differs by region at this time
(initial storefronts: United States, India).

---

## 7. Regulated industry / protected material

Vittora is not a financial institution and does not require special
authorization. It does not connect to bank accounts, does not move money,
does not process payments, and does not provide licensed financial, tax,
legal, or investment advice — this is stated explicitly in the app's Terms
of Service and on the Tax Estimator screen. All calculations (budgets,
tax estimates, reports) are derived solely from data the user manually
enters and are clearly presented as informational tools, not professional
advice. No third-party protected material (financial data feeds, licensed
content, etc.) is used.

---

## After submitting

Paste sections 1–7 above (with the recording uploaded separately and
device list in §2 filled in) into **both** the iOS and macOS app's Review
Information → Notes field before resubmitting. Since both platforms got
the identical templated 2.1 request, the same notes apply to both — no
need to write two different responses.

---

## Paste-ready version (fits the 4000-character limit)

**As saved in App Store Connect for 1.8.2 (2026-12-06).** iOS ~3745 characters,
Mac ~3711. The two differ only in item 2 (devices), item 4 (how to add a
transaction, App Lock wording, receipt scanning is iPhone and iPad only) and item 5 (no
VisionKit on Mac). Item 1 says no recording is attached: none is, so don't claim one.
Re-check items 4 and 5 against the build before each submission — a new Pro feature,
framework or network request belongs there. The expanded sections above are older and
stale on Pro, tax countries and Apple Intelligence; trust this block over them.

### iOS / iPadOS

```
1. Screen recording: not attached to this update; we can provide one on request

2. Devices and OS tested on
- iPhone 17, iOS 26.x (physical device)
- iPad Pro 13" (M5), iPadOS 26.x (physical device)

3. App purpose and target audience
Vittora is a personal finance app for iPhone, iPad, Apple Watch and Mac. It helps individuals and households track income and expenses, manage category budgets (including sharing budgets with a household through iCloud), save toward goals, split shared expenses, track money lent or borrowed, ask plain-language questions about their own records, and get an educational income-tax estimate for the U.S., U.K., Canada, Australia or India.

Target audience: salaried individuals, freelancers and households who want manual, privacy-first expense tracking without linking a bank account or handing data to an aggregator. Data stays on-device and, optionally, syncs only through the user's own private iCloud — never a server we operate.

4. Setup and access instructions
No login, account or demo credentials exist or are needed — Vittora has no accounts, sign-up or auth server. On first launch the user completes local onboarding (name, currency) and lands in the app with an empty state.

To populate it, add a transaction with the "+" button on the Dashboard, or create a Budget or Savings Goal from their tabs. Bank statements (OFX, QFX, QIF, CSV) can also be imported from the Transactions screen (Import Transactions).

App Lock (Face ID/Touch ID) is optional and off by default.

In-app purchases: Vittora is free to download. Vittora Pro (monthly, yearly with a 7-day free trial, or a one-time Lifetime purchase) unlocks Ask About Your Money, tax estimates and regime comparison, health score, spending outlook, cash-flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export and unlimited receipt scanning. Opening any Pro feature shows the paywall, which has Restore Purchases and Terms/Privacy links. Records, sync, splits, household sharing and CSV export stay free.

5. External services, tools, or platforms
No third-party SDKs, analytics, ad networks or backend servers. Apple frameworks only:
- iCloud (CloudKit): optional private sync between the user's own devices, and CloudKit sharing for household budgets.
- StoreKit 2: purchases; entitlement is checked on-device, no server validation.
- Apple Intelligence (Foundation Models), where available: an on-device month summary and help understanding Ask questions. Every figure is computed from the user's records, not by the model.
- VisionKit: on-device receipt scanning.
- Contacts: optional, user-initiated import of a name/photo for a payee or debt.
- LocalAuthentication: optional App Lock; the app receives only pass/fail.
- App Intents: Siri/Shortcuts actions such as Log Expense.
The only network request outside iCloud is optional and user-initiated: Settings › Exchange Rates can download the European Central Bank's public daily rates (ecb.europa.eu). Nothing about the user is sent.

6. Regional differences
Core features work identically in every region. The user picks a currency (formatting only) and a tax country in their tax profile; every estimator is available to any user regardless of storefront. Nothing is geofenced.

7. Regulated industry / protected material
Vittora is not a financial institution and needs no special authorization. It does not connect to bank accounts, move money, process payments, or provide licensed financial, tax, legal or investment advice — stated in the Terms of Service and on the Tax Estimator screen. All calculations derive solely from data the user enters or imports and are presented as informational tools. No third-party protected material is used.
```

### macOS

```
1. Screen recording: not attached to this update; we can provide one on request

2. Devices and OS tested on
- Mac mini (M4 Pro), macOS 27.x (physical device)

3. App purpose and target audience
Vittora is a personal finance app for iPhone, iPad, Apple Watch and Mac. It helps individuals and households track income and expenses, manage category budgets (including sharing budgets with a household through iCloud), save toward goals, split shared expenses, track money lent or borrowed, ask plain-language questions about their own records, and get an educational income-tax estimate for the U.S., U.K., Canada, Australia or India.

Target audience: salaried individuals, freelancers and households who want manual, privacy-first expense tracking without linking a bank account or handing data to an aggregator. Data stays on-device and, optionally, syncs only through the user's own private iCloud — never a server we operate.

4. Setup and access instructions
No login, account or demo credentials exist or are needed — Vittora has no accounts, sign-up or auth server. On first launch the user completes local onboarding (name, currency) and lands in the app with an empty state.

To populate it, add a transaction from the Dashboard's Quick Actions (Expense, Income, Transfer), or create a Budget or Savings Goal from their tabs. Bank statements (OFX, QFX, QIF, CSV) can also be imported from the Transactions screen (Import Transactions).

App Lock (Touch ID or password) is optional and off by default.

In-app purchases: Vittora is free to download. Vittora Pro (monthly, yearly with a 7-day free trial, or a one-time Lifetime purchase) unlocks Ask About Your Money, tax estimates and regime comparison, health score, spending outlook, cash-flow forecast, subscription audit, 50/30/20, emergency fund, custom reports with PDF export and unlimited receipt scanning (iPhone and iPad). Opening any Pro feature shows the paywall, which has Restore Purchases and Terms/Privacy links. Records, sync, splits, household sharing and CSV export stay free.

5. External services, tools, or platforms
No third-party SDKs, analytics, ad networks or backend servers. Apple frameworks only:
- iCloud (CloudKit): optional private sync between the user's own devices, and CloudKit sharing for household budgets.
- StoreKit 2: purchases; entitlement is checked on-device, no server validation.
- Apple Intelligence (Foundation Models), where available: an on-device month summary and help understanding Ask questions. Every figure is computed from the user's records, not by the model.
- Contacts: optional, user-initiated import of a name/photo for a payee or debt.
- LocalAuthentication: optional App Lock; the app receives only pass/fail.
- App Intents: Siri/Shortcuts actions such as Log Expense.
The only network request outside iCloud is optional and user-initiated: Settings › Exchange Rates can download the European Central Bank's public daily rates (ecb.europa.eu). Nothing about the user is sent.

6. Regional differences
Core features work identically in every region. The user picks a currency (formatting only) and a tax country in their tax profile; every estimator is available to any user regardless of storefront. Nothing is geofenced.

7. Regulated industry / protected material
Vittora is not a financial institution and needs no special authorization. It does not connect to bank accounts, move money, process payments, or provide licensed financial, tax, legal or investment advice — stated in the Terms of Service and on the Tax Estimator screen. All calculations derive solely from data the user enters or imports and are presented as informational tools. No third-party protected material is used.
```
