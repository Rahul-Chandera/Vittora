# What's New — 1.9.0

App Store "What's New in This Version" copy. Users are coming from 1.8.2.

1.9.0 is the first release with the native Apple Vision Pro app (#339, #340),
plus the December 2026 batch: 2027 tax years (#331, #336), PDF and Excel
statement import (#335), multi-currency split groups (#333), GST paid on business
expenses (#338) and capital gains in the India filing pack (#332).

**Version number.** 1.9.0, not 1.8.3: a new platform and two schema versions
(V10, V11) are not a patch. Bump `MARKETING_VERSION` in every target, the Watch
included (see the release-bundle notes).

**iOS/iPadOS vs Mac vs visionOS.**
- iOS/iPadOS and Mac use the text below. The Mac text is the same except the
  Vision Pro section, which becomes one line.
- The **visionOS** platform is new in App Store Connect, so its first version
  shows no What's New. Its listing is `metadata-visionos.md`.

**Localizations.** English goes into en-US and en-IN; Spanish into es-MX.

Claim rules:
- **Vittora Pro** is named only where a feature is Pro: the tax estimates (the
  Tax Estimator is `proGated`) and the filing pack inside it. GST Credits is a
  free report (`ReportType.requiresPro == false`), Category Breakdown and its 3D
  view are free, and Splits and Savings are free.
- **Report windows are Vision Pro only** (`ReportWindowView.swift` is
  `#if os(visionOS)`). Don't say "open reports in a new window" for iPad or Mac.
- **PDF import** names no bank. The parser is generic and has not been tried on
  a real HDFC/ICICI/SBI/Axis PDF (#335). Say what it does: rows it can't prove
  are skipped and counted, never guessed.
- **Quebec 2027** uses 2026 figures with a warning in the estimate, and
  Australia 2027-28's Medicare thresholds and super cap are carried forward with
  a warning. The copy says "2027 tax year", not "every 2027 figure".
- **GST** appears only when the app's currency is INR, AUD, NZD, SGD (GST) or
  CAD (GST/HST). The copy names the countries, not "everywhere".
- No Apple Pay, Apple Wallet or FinanceKit. No competitor names.

Deliberately not listed:
- UK 2027-28 and India 2027-28: held back on purpose (no Finance Act or Budget
  yet).
- The Budgets progress-bar performance change (#341), if it ships: there's no
  user-visible change to name.

---

## English

```
VITTORA ON APPLE VISION PRO
• Vittora now runs natively on Apple Vision Pro, with your data synced through iCloud as on your other devices
• Open any report in its own window and place several side by side
• See Category Breakdown in 3D: your top categories as bars you can turn around
• Step into Planning Space to see every savings goal as a column filled to its progress

STATEMENTS AS PDF AND EXCEL
• Import Transactions now reads bank statements as PDF and Excel files, including older .xls downloads
• Password-protected PDF statements open with their password, which is never stored
• Vittora uses the running balance to tell money in from money out, and skips and counts any row it can't be sure of instead of guessing

SPLITS IN MORE THAN ONE CURRENCY
• Give a split group the currency you'll settle in, and add each expense in the currency you paid
• The exchange rate fills in from Settings › Exchange Rates and you can change it. Balances and Settle Up add up in the group's currency

GST ON BUSINESS EXPENSES
• In India, Australia, New Zealand, Singapore and Canada (GST/HST), record the GST you paid on an expense
• The new GST Credits report totals it by quarter, with the expenses behind each total

TAX
• 2027 tax year for the United States and Canada, and 2027-28 for Australia with its new 14% rate (Vittora Pro)
• The India filing pack now lists the capital gains you declared, for your CA (Vittora Pro)

Still no accounts, no ads, no tracking — your data stays on your devices.
```

---

## Spanish — es-MX

```
VITTORA EN APPLE VISION PRO
• Vittora ahora funciona de forma nativa en Apple Vision Pro, con tus datos sincronizados por iCloud como en tus otros dispositivos
• Abre cualquier informe en su propia ventana y coloca varios lado a lado
• Ve el Desglose por categoría en 3D: tus categorías principales como barras que puedes girar
• Entra en el Espacio de planificación para ver cada meta de ahorro como una columna llena según su avance

ESTADOS DE CUENTA EN PDF Y EXCEL
• Importar transacciones ahora lee estados de cuenta en archivos PDF y Excel, incluidas las descargas .xls más antiguas
• Los estados de cuenta en PDF protegidos con contraseña se abren con ella, y nunca se guarda
• Vittora usa el saldo para distinguir el dinero que entra del que sale, y omite y cuenta cualquier fila de la que no esté seguro en lugar de adivinar

DIVISIONES EN MÁS DE UNA MONEDA
• Asigna a un grupo la moneda en la que van a liquidar, y añade cada gasto en la moneda en que pagaste
• El tipo de cambio se completa desde Ajustes › Tipos de cambio y puedes cambiarlo. Los saldos y Saldar cuentas suman en la moneda del grupo

GST EN GASTOS DEL NEGOCIO
• En India, Australia, Nueva Zelanda, Singapur y Canadá (GST/HST), registra el GST que pagaste en un gasto
• El nuevo informe Créditos de GST lo suma por trimestre, con los gastos detrás de cada total

IMPUESTOS
• Año fiscal 2027 para Estados Unidos y Canadá, y 2027-28 para Australia con su nueva tasa del 14 % (Vittora Pro)
• El paquete para tu contador de India ahora incluye las ganancias de capital que declaraste (Vittora Pro)

Sigue sin cuentas, sin anuncios y sin rastreo: tus datos se quedan en tus dispositivos.
```

---

## Hindi — hi

```
APPLE VISION PRO पर VITTORA
• Vittora अब Apple Vision Pro पर नेटिव रूप से चलता है, और आपका डेटा बाकी डिवाइस की तरह iCloud से सिंक होता है
• कोई भी रिपोर्ट उसकी अपनी विंडो में खोलें और कई रिपोर्ट साथ-साथ रखें
• कैटेगरी के अनुसार विवरण को 3D में देखें: आपकी मुख्य कैटेगरी ऐसे बार में, जिन्हें आप घुमा सकते हैं
• योजना स्पेस में जाकर हर बचत लक्ष्य को उसकी प्रगति तक भरे एक कॉलम के रूप में देखें

PDF और EXCEL में स्टेटमेंट
• "लेन-देन इम्पोर्ट करें" अब PDF और Excel फ़ाइलों में बैंक स्टेटमेंट पढ़ता है, पुराने .xls डाउनलोड भी
• पासवर्ड वाले PDF स्टेटमेंट उनके पासवर्ड से खुलते हैं, और पासवर्ड कभी सेव नहीं होता
• पैसा आया या गया, यह Vittora बैलेंस से तय करता है; जिस पंक्ति के बारे में वह पक्का नहीं है, उसका अंदाज़ा लगाने की बजाय उसे छोड़कर गिन लेता है

एक से ज़्यादा मुद्राओं में स्प्लिट
• स्प्लिट ग्रुप को वह मुद्रा दें जिसमें हिसाब होगा, और हर खर्च उसी मुद्रा में जोड़ें जिसमें आपने भुगतान किया
• विनिमय दर सेटिंग्स › विनिमय दरें से अपने-आप भरती है और आप उसे बदल सकते हैं। बैलेंस और "हिसाब बराबर करें" ग्रुप की मुद्रा में जुड़ते हैं

व्यावसायिक खर्चों पर GST
• भारत, ऑस्ट्रेलिया, न्यूज़ीलैंड, सिंगापुर और कनाडा (GST/HST) में किसी खर्च पर चुकाया गया GST दर्ज करें
• नई "GST क्रेडिट" रिपोर्ट इसे तिमाही के हिसाब से जोड़ती है, हर कुल के पीछे के खर्चों के साथ

टैक्स
• अमेरिका और कनाडा के लिए टैक्स वर्ष 2027, और ऑस्ट्रेलिया के लिए 2027-28 उसकी नई 14% दर के साथ (Vittora Pro)
• भारत का फ़ाइलिंग पैक अब आपके घोषित पूंजीगत लाभ भी दिखाता है, आपके CA के लिए (Vittora Pro)

अब भी कोई अकाउंट नहीं, कोई विज्ञापन नहीं, कोई ट्रैकिंग नहीं — आपका डेटा आपके डिवाइस पर ही रहता है।
```

---

## Mac

Same text, with the Vision Pro section reduced to one line:

- en: `• Vittora is now also on Apple Vision Pro, synced with your Mac through iCloud`
- es: `• Vittora ahora también está en Apple Vision Pro, sincronizado con tu Mac por iCloud`
- hi: `• Vittora अब Apple Vision Pro पर भी है, जो iCloud से आपके Mac के साथ सिंक होता है`

Heading for that line: "ALSO ON APPLE VISION PRO" / "TAMBIÉN EN APPLE VISION PRO" /
"APPLE VISION PRO पर भी".

---

## Notes

- Terminology follows the shipped catalogue: *Espacio de planificación / योजना
  स्पेस*, *Ver en 3D / 3D में देखें*, *Desglose por categoría / कैटेगरी के अनुसार
  विवरण*, *Abrir en una ventana nueva / नई विंडो में खोलें*, *Créditos de %@ /
  %@ क्रेडिट*, *Liquidar en / निपटान की मुद्रा*, *Pagado en / भुगतान की मुद्रा*,
  *Saldar cuentas / हिसाब बराबर करें*, *Tipos de cambio / विनिमय दरें*,
  *Importar transacciones / लेन-देन इम्पोर्ट करें*.
- Limit is 4000 characters per locale.
- Before release: deploy the CloudKit Production schema for V10 (split
  currency fields) and V11 (`SDTransaction.gstAmount`).
