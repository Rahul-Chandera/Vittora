# What's New — 1.9.1

App Store "What's New in This Version" copy. Users are coming from 1.9.0.
App Store Connect copies 1.9.0's notes into the 1.9.1 draft: replace them
before submitting.

1.9.1 adds one thing: **Import a statement** on the empty Transactions screen.
Before it, import lived only in the list's overflow menu, which an empty list
does not show, so a new user with a statement had no way in. The account
prerequisite is unchanged: with no account, the sheet says to add one and
offers no Import. Statement processing stays on the device.

Claim rules: names no bank, claims no bank coverage, no Apple Pay, Apple Wallet
or FinanceKit, no competitor names.

## English (U.S.) and English (U.K.)

```
Starting with an empty transaction list? You can now open statement import directly from that screen and review your transactions before saving.
```

## Hindi

```
अब लेनदेन की खाली सूची से सीधे बैंक स्टेटमेंट इम्पोर्ट करें और सेव करने से पहले लेनदेन जाँचें।
```

## Spanish (Mexico)

```
Ahora puedes importar un estado de cuenta directamente desde la lista de transacciones vacía y revisar los movimientos antes de guardarlos.
```

The empty-state action is in the shared Transactions screen, so it is in the
Mac and visionOS builds too. Their 1.9.0 submissions are left as they are; if
either platform later ships 1.9.1, use the same text.
