# App Store Metadata — visionOS platform tab (1.9.0)

**New 2026-12-09.** 1.9.0 is the first native Apple Vision Pro build, so the
visionOS platform is new in App Store Connect. App name and subtitle are shared
with the other platforms; promotional text, description, keywords and
screenshots are this tab's own. Its first version shows no What's New.

**Checked against the visionOS build, not copied from the iOS listing.** Dropped
because they do not ship on Vision Pro:
- Apple Watch, widgets, Live Activities and the Dynamic Island: `VittoraWidgets`
  and `VittoraWatch` do not build for `xros`.
- Receipt and document scanning, including "unlimited scanning" in the Pro
  paragraph: Vision Pro gives apps no camera feed for VisionKit's scanners.
- Face ID / Touch ID: the lock uses Optic ID there (`AppLockView` handles
  `.opticID`), so the bullet says "app lock" without naming a sensor.

Kept, because they are in the `xros` build: every report, Year in Review, PDF
export, statement import (PDF, Excel, OFX, QFX, QIF, CSV), multi-currency split
groups, household sharing, Ask About Your Money, the tax estimates and app lock.

Spatial claims, each checked in code:
- "any report in its own window": every card in `ReportsHomeView` carries
  `OpenReportWindowButton`, and every report screen has it in the toolbar.
- "turn with a drag": `SpendingVolumeView` rotates its turntable on drag.
- "hidden while Vittora is locked": report windows, the 3D chart and Planning
  Space render through `LockAwareSceneContent`, which shows a lock notice
  instead of figures until the main window is unlocked.

Claim rules from `WHATS_NEW_1.9.0.md` apply: Vittora Pro named only for Pro
features, no bank named for PDF import, no Wallet / Apple Pay wording.

Terminology follows the shipped catalogue: *Desglose por categoría / कैटेगरी के
अनुसार विवरण*, *Espacio de planificación / योजना स्पेस*.

**Screenshots** (3840 × 2160, simulator captures; no framing script exists for
visionOS yet): `Marketing/AppStore/raw/vision-pro/` (en), `vision-pro-es/`,
`vision-pro-hi/`, four each in upload order: 01 3D chart, 02 Planning Space,
03 Dashboard, 04 Budgets. The hi set shows rupees; en and es show USD.

---

## English — en-US (and en-IN)

### Promotional Text (170 max)

```
Vittora on Apple Vision Pro: open reports in their own windows, turn your spending in 3D, and step among your savings goals. No bank linking, no ads, no data sold.
```

### Description (4000 max)

```
Vittora is the personal finance app that never asks for your bank password, now made for Apple Vision Pro.

No bank linking, and no third-party aggregators reading your statements. You enter what you spend, and everything stays in your private iCloud: encrypted, synced with your iPhone, iPad and Mac, and fully usable offline.

MADE FOR VISION PRO
• Open any report in its own window and place several side by side
• See Category Breakdown in 3D: your top categories as bars you can turn with a drag
• Step into Planning Space to see every savings goal as a column filled to its progress
• Report windows, the 3D chart and Planning Space show nothing while Vittora is locked

TRACK EVERY DOLLAR
• Log expenses, income and transfers in seconds
• Category suggestions that learn from your own history, on your device
• Categories with sub-categories, payees, accounts and payment methods
• Import bank statements as PDF, Excel, OFX, QFX, QIF or CSV, and exports from other budgeting apps
• Accounts in more than one currency, added up in your main currency

ASK ABOUT YOUR MONEY
• Ask in your own words: "how much did I spend on dining last month?"
• Every figure comes from your own records; with Apple Intelligence it understands more ways of asking

BUDGETS AND SAVINGS
• Weekly, monthly, quarterly or yearly budgets per category, with warnings before you overspend
• Assign Money gives this month's income a job, category by category
• Household sharing through iCloud: shared budgets, spending by member, and control over who can edit
• Savings goals and sinking funds, with a warning when goals claim more than their account holds

REPORTS THAT EXPLAIN YOUR MONEY
• Financial health score, and a spending outlook with what-if scenarios
• Net worth over time, cash-flow forecast, and your Year in Review
• Category breakdown, 50/30/20, emergency fund, subscription audit, custom reports and PDF export

TAX ESTIMATES FOR FIVE COUNTRIES
• United States, United Kingdom, Canada, Australia and India; educational estimates, calculated on your device

SPLIT & SETTLE
• Split group expenses in the currency each was paid in, and settle up in the group's currency

PRIVATE BY DESIGN
• Works fully offline; sync is optional and goes only through your personal iCloud
• App lock, and no ads, trackers or analytics sold to anyone
• Delete all your data at any time

English, Spanish and Hindi, with VoiceOver and Dynamic Type throughout.

Vittora is free to use, on every device. Your records, splits, household sharing, iCloud sync and CSV export stay free, always. Vittora Pro is an optional upgrade that unlocks Ask About Your Money and the forward-looking analysis: tax estimates, health score, spending outlook, cash-flow forecast, subscription audit, 50/30/20, emergency fund, and custom reports with PDF export. It is available monthly, yearly with a 7-day free trial, or as a one-time Lifetime purchase.
```

### Keywords (100 max)

Same as the iOS tab, so the two platforms rank on the same terms.

```
budget,expense tracker,money manager,spending,savings,shared budget,no bank login,tax calculator
```

---

## Spanish — es-MX

### Promotional Text (170 max)

```
Vittora en Apple Vision Pro: abre informes en su propia ventana, gira tus gastos en 3D y recorre tus metas de ahorro. Sin conectar tu banco y sin anuncios.
```

### Description (4000 max)

```
Vittora es la app de finanzas personales que nunca te pide la contraseña de tu banco, ahora hecha para Apple Vision Pro.

Sin conexión bancaria y sin servicios externos leyendo tus estados de cuenta. Tú registras lo que gastas y todo se queda en tu iCloud privado: cifrado, sincronizado con tu iPhone, iPad y Mac, y totalmente funcional sin internet.

HECHA PARA VISION PRO
• Abre cualquier informe en su propia ventana y coloca varios lado a lado
• Ve el Desglose por categoría en 3D: tus categorías principales como barras que giras al arrastrar
• Entra en el Espacio de planificación para ver cada meta de ahorro como una columna llena según su avance
• Las ventanas de informes, el gráfico 3D y el Espacio de planificación no muestran nada mientras Vittora está bloqueada

REGISTRA CADA MONTO
• Anota gastos, ingresos y transferencias en segundos
• Categorías y subcategorías sugeridas según tu historial, en tu dispositivo; beneficiarios y cuentas
• Importa estados de cuenta en PDF, Excel, OFX, QFX, QIF o CSV, y exportaciones de otras apps de presupuesto
• Cuentas en varias monedas, sumadas en tu moneda principal

PREGUNTA SOBRE TU DINERO
• Pregunta con tus palabras: «¿cuánto gasté en restaurantes el mes pasado?»
• Cada cifra sale de tus propios registros; con Apple Intelligence entiende más formas de preguntar

PRESUPUESTOS Y AHORRO
• Presupuestos semanales, mensuales, trimestrales o anuales por categoría, con avisos antes de pasarte
• Asignar dinero reparte los ingresos del mes por categoría
• Hogar compartido por iCloud: presupuestos en común, gasto por miembro y control de quién edita
• Metas de ahorro y fondos compartidos, con un aviso si las metas reclaman más de lo que tiene su cuenta

INFORMES QUE EXPLICAN TU DINERO
• Salud financiera y una perspectiva de gastos con escenarios de «qué pasaría si»
• Patrimonio neto en el tiempo, pronóstico de flujo de efectivo y tu año en resumen
• Desglose por categoría, 50/30/20, fondo de emergencia, auditoría de suscripciones, informes personalizados y PDF

IMPUESTOS PARA CINCO PAÍSES
• Estados Unidos, Reino Unido, Canadá, Australia e India; estimaciones educativas, calculadas en tu dispositivo

PRESTA Y DIVIDE
• Divide gastos de grupo en la moneda en que pagaste cada uno, y salda cuentas en la moneda del grupo

PRIVADA POR DISEÑO
• Funciona sin internet; la sincronización es opcional y solo por tu iCloud personal
• Bloqueo de la app, y sin anuncios, rastreadores ni analíticas vendidas a nadie
• Borra todos tus datos cuando quieras

En español, inglés e hindi, con VoiceOver y texto dinámico en toda la app.

Vittora es gratis, en todos tus dispositivos. Tus registros, tus gastos compartidos, el hogar compartido, la sincronización con iCloud y la exportación a CSV siguen siendo gratis, siempre. Vittora Pro es una mejora opcional que desbloquea Pregunta sobre tu dinero y el análisis de futuro: estimaciones fiscales, salud financiera, perspectiva de gastos, pronóstico de flujo de efectivo, auditoría de suscripciones, 50/30/20, fondo de emergencia e informes personalizados con PDF. Está disponible por mes, por año con 7 días de prueba gratis, o como compra única Lifetime.
```

### Keywords (100 max)

```
presupuesto,gastos,ahorro,dinero,control de gastos,recibos,presupuesto compartido,sin banco
```

Note: `recibos` is kept to match the iOS tab, even though Vision Pro cannot scan
receipts; documents can still be attached from Files. Swap it for `finanzas`
if the store team prefers the visionOS keywords to describe only this build.

---

## Hindi — hi

### Promotional Text (170 max)

```
Apple Vision Pro पर Vittora: रिपोर्ट उनकी अपनी विंडो में खोलें, खर्च को 3D में घुमाएँ और अपने बचत लक्ष्यों के बीच जाएँ। कोई बैंक लिंकिंग नहीं, कोई विज्ञापन नहीं।
```

### Description (4000 max)

```
Vittora वह पर्सनल फाइनेंस ऐप है जो आपसे कभी बैंक का पासवर्ड या OTP नहीं माँगती, अब Apple Vision Pro के लिए बनी।

कोई बैंक लिंकिंग नहीं। कोई अकाउंट एग्रीगेटर आपके स्टेटमेंट नहीं पढ़ता। आप जो खर्च करते हैं वह आप दर्ज करते हैं, और सब कुछ आपके निजी iCloud में रहता है — एन्क्रिप्टेड, आपके iPhone, iPad और Mac के साथ सिंक, और ऑफ़लाइन भी पूरी तरह काम करता है।

VISION PRO के लिए बनी
• कोई भी रिपोर्ट उसकी अपनी विंडो में खोलें और कई रिपोर्ट साथ-साथ रखें
• कैटेगरी के अनुसार विवरण को 3D में देखें: आपकी मुख्य कैटेगरी ऐसे बार में, जिन्हें आप खींचकर घुमा सकते हैं
• योजना स्पेस में जाकर हर बचत लक्ष्य को उसकी प्रगति तक भरे एक कॉलम के रूप में देखें
• Vittora लॉक होने पर रिपोर्ट विंडो, 3D चार्ट और योजना स्पेस कोई आँकड़ा नहीं दिखाते

हर रुपया ट्रैक करें
• सेकंडों में खर्च, आय और ट्रांसफ़र दर्ज करें — UPI, कार्ड या कैश
• कैटेगरी सुझाव जो आपकी अपनी हिस्ट्री से सीखते हैं, आपके डिवाइस पर ही
• बैंक स्टेटमेंट इम्पोर्ट करें: PDF, Excel, OFX, QIF या CSV; UPI के लंबे विवरण पेयी के नाम में बदल जाते हैं
• कई मुद्राओं के अकाउंट, आपकी मुख्य मुद्रा में जोड़कर

अपने पैसों के बारे में पूछें
• अपने शब्दों में पूछें: "पिछले महीने बाहर खाने पर कितना खर्च हुआ?"
• हर आँकड़ा आपके अपने रिकॉर्ड से; Apple Intelligence के साथ और तरह के सवाल भी समझता है

भारत का टैक्स, आपके लिए हिसाब लगाया हुआ
• पुराने और नए रिजीम की तुलना (अमेरिका, UK, कनाडा और ऑस्ट्रेलिया के अनुमान भी)
• आपके CA के लिए फ़ाइलिंग पैक: साल की आय, घोषित कटौतियाँ और कैपिटल गेन, और रिजीम तुलना, एक PDF में
• व्यावसायिक खर्चों पर चुकाया गया GST दर्ज करें; "GST क्रेडिट" रिपोर्ट उसे तिमाही के हिसाब से जोड़ती है

बजट और बचत
• हर कैटेगरी के लिए साप्ताहिक, मासिक, तिमाही या सालाना बजट, खर्च बढ़ने से पहले चेतावनी के साथ
• पैसे बाँटें: इस महीने की आमदनी हर कैटेगरी को सौंपें
• घर के साथ साझा बजट: iCloud से परिवार के साथ, हर सदस्य का खर्च देखें और चुनें कि कौन बदलाव करे
• बचत लक्ष्य और सिंकिंग फ़ंड

रिपोर्ट जो आपका पैसा समझाएँ
• वित्तीय स्वास्थ्य स्कोर, और "क्या हो अगर" परिदृश्यों के साथ खर्च आउटलुक
• समय के साथ नेट वर्थ, कैश फ़्लो पूर्वानुमान और आपके साल की समीक्षा
• कैटेगरी ब्रेकडाउन, 50/30/20, आपातकालीन फंड ट्रैकर, सब्सक्रिप्शन ऑडिट, कस्टम रिपोर्ट और PDF एक्सपोर्ट

स्प्लिट और सेटल
• ग्रुप के खर्च उसी मुद्रा में बाँटें जिसमें भुगतान हुआ, और हिसाब ग्रुप की मुद्रा में चुकाएँ

निजता, डिज़ाइन से
• पूरी तरह ऑफ़लाइन काम करती है; सिंक वैकल्पिक है और सिर्फ़ आपके निजी iCloud से होता है
• ऐप लॉक; कोई विज्ञापन नहीं, कोई ट्रैकर नहीं, किसी को बेचा गया कोई एनालिटिक्स नहीं
• अपना सारा डेटा जब चाहें मिटाएँ

हिंदी, अंग्रेज़ी और स्पैनिश में, पूरे ऐप में VoiceOver और डायनामिक टाइप के साथ।

Vittora मुफ़्त है, हर डिवाइस पर। आपके रिकॉर्ड, आपके स्प्लिट, घर के साथ साझा बजट, iCloud सिंक और CSV एक्सपोर्ट हमेशा मुफ़्त रहेंगे। Vittora Pro एक वैकल्पिक अपग्रेड है जो अनलॉक करता है: अपने पैसों के बारे में पूछें, टैक्स अनुमान, रिजीम तुलना और CA फ़ाइलिंग पैक, वित्तीय स्वास्थ्य स्कोर, खर्च आउटलुक, कैश फ़्लो पूर्वानुमान, सब्सक्रिप्शन ऑडिट, 50/30/20, आपातकालीन फंड ट्रैकर और कस्टम रिपोर्ट। यह मासिक, वार्षिक (7 दिन मुफ़्त ट्रायल के साथ), या एक बार की Lifetime खरीद के रूप में उपलब्ध है।
```

### Keywords (100 max)

```
बजट,खर्च,बचत,पैसा,टैक्स,80c,आयकर,खर्च ट्रैकर,साझा बजट,बिना बैंक
```
