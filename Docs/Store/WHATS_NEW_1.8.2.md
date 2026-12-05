# What's New — 1.8.2

App Store "What's New in This Version" copy. Users are coming from 1.8.1.

1.8.2 is the features release that came out of the October research review:
asking questions, zero-based budgeting, Shortcuts logging, bank-statement
import, multi-currency totals and the India filing pack (#316–#324).

**iOS/iPadOS vs Mac.** The Mac listing has its own text, under "Mac" below. It
drops the Fixes (iPhone Duo and iPad only), Log Expense from Message, and Siri,
the Action button and tap-to-pay automations, which are iPhone things. The Log
Expense action itself is in the Mac app's Shortcuts. Everything else is the
same code on the Mac.

**Localizations.** English goes into en-US and en-IN; Spanish into es-MX.

Claim rules:
- AI is named only for Ask About Your Money, and only as "with Apple
  Intelligence it understands more ways of asking". It works without Apple
  Intelligence (keyword rules), and the model never produces a figure: every
  number is computed from the ledger (`MoneyQuestion`, `MoneyAnswerEngine`).
- Vittora Pro is named only where a feature is Pro: Ask (`AskMoneyView`
  `.proGated`) and the filing pack (inside the Pro-gated Tax Estimator).
  Assign Money, Shortcuts, import and exchange rates are free.
- Multi-currency says "dashboard, net worth and spending reports", not "all
  reports": the Cash Flow Forecast still uses unconverted amounts.
- The ECB download sends nothing about the user (the in-app footer says so),
  so the closing privacy line still holds.
- No Apple Pay or Apple Wallet: Wallet import ships dark (#321), and "Apple Pay"
  in intent metadata is what got build 15 rejected (ITMS-90626). "Tap to pay"
  is the wording.
- No competitor names. Assign Money is described by what it does, not as a
  YNAB replacement.
- The filing pack is "a summary of your own records to discuss with your CA,
  not a tax return", matching the PDF's own footer.

Deliberately not listed:
- The App Store rating prompt (#316): not something to announce.
- Merchant category codes for Wallet import (#321): ships dark.

---

## English

```
ASK ABOUT YOUR MONEY (VITTORA PRO)
• Type a question in your own words, such as "how much did I spend on dining last month?", and get the answer from your own records. Find it in Reports
• With Apple Intelligence it understands more ways of asking. Every figure is calculated from your transactions, on your device

ASSIGN MONEY
• Give this month's income a job. In Budgets, Assign Money shows what's ready to assign and lets you set an amount for each category
• Each amount becomes that category's monthly budget, and whatever you don't spend carries into next month

LOG EXPENSES WITH SHORTCUTS
• New Log Expense action: amount, payee, category, how you paid and a note, without opening Vittora. Use it with Siri, the Action button, or an automation that runs when you tap to pay
• Log Expense from Message takes a bank, card or UPI payment alert from a Shortcuts automation you set up and logs only money that has left your account. Vittora never reads your messages itself

IMPORT YOUR BANK STATEMENTS
• Import Transactions now takes OFX, QFX and QIF files and the CSV statements banks let you download, as well as exports from other budgeting apps
• Long UPI narrations on Indian bank statements are cut down to the payee's name

MORE THAN ONE CURRENCY
• If your accounts are in different currencies, the dashboard, net worth and spending reports now add them up in your main currency
• Enter rates yourself in Settings › Exchange Rates, or download the European Central Bank's daily rates. Only the rates are downloaded; nothing about you is sent

FILING PACK FOR YOUR CA (INDIA, VITTORA PRO)
• In the Tax Estimator, export a PDF of the financial year: income by category, the deductions you declared, spending that may support 80C, 80D, NPS, 80E, donations or rent, and the old vs new regime estimate
• It's a summary of your own records to discuss with your CA, not a tax return

FIXES
• On iPhone Duo's inner display and iPad mini, transaction rows no longer cut off names or wrap the amount
• On iPad, Transactions keeps the list and details side by side after you rotate to landscape

Still no accounts, no ads, no tracking — your data stays on your devices.
```

---

## Spanish — es-MX

```
PREGUNTA SOBRE TU DINERO (VITTORA PRO)
• Escribe una pregunta con tus propias palabras, como "¿cuánto gasté en restaurantes el mes pasado?", y obtén la respuesta de tus propios registros. Está en Informes
• Con Apple Intelligence entiende más formas de preguntar. Cada cifra se calcula a partir de tus transacciones, en tu dispositivo

ASIGNAR DINERO
• Dale una tarea a cada parte de tus ingresos del mes. En Presupuestos, Asignar dinero muestra lo que está listo para asignar y te deja fijar un monto para cada categoría
• Cada monto se convierte en el presupuesto mensual de esa categoría, y lo que no gastes pasa al mes siguiente

REGISTRA GASTOS CON ATAJOS
• Nueva acción Registrar gasto: monto, beneficiario, categoría, cómo pagaste y una nota, sin abrir Vittora. Úsala con Siri, el botón Acción o una automatización que se ejecute al pagar con el teléfono
• Registrar gasto desde mensaje toma una alerta de pago de tu banco, tarjeta o UPI desde una automatización de Atajos que tú configuras, y registra solo el dinero que salió de tu cuenta. Vittora nunca lee tus mensajes por su cuenta

IMPORTA TUS ESTADOS DE CUENTA
• Importar transacciones ahora acepta archivos OFX, QFX y QIF y los estados de cuenta en CSV que descargas de tu banco, además de las exportaciones de otras apps de presupuesto
• Las descripciones largas de UPI en los estados de cuenta de bancos de la India se reducen al nombre del beneficiario

MÁS DE UNA MONEDA
• Si tus cuentas están en distintas monedas, el panel, el patrimonio neto y los informes de gastos ahora las suman en tu moneda principal
• Escribe tú mismo los tipos de cambio en Ajustes › Tipos de cambio, o descarga los tipos diarios del Banco Central Europeo. Solo se descargan los tipos; no se envía nada sobre ti

PAQUETE PARA TU CONTADOR (INDIA, VITTORA PRO)
• En el Estimador fiscal, exporta un PDF del año fiscal: ingresos por categoría, las deducciones que declaraste, los gastos que pueden respaldar 80C, 80D, NPS, 80E, donativos o renta, y la estimación del régimen antiguo frente al nuevo
• Es un resumen de tus propios registros para revisar con tu contador, no una declaración de impuestos

CORRECCIONES
• En la pantalla interior del iPhone Duo y en el iPad mini, las filas de transacciones ya no cortan los nombres ni parten el monto
• En el iPad, Transacciones mantiene la lista y los detalles lado a lado después de girarlo a horizontal

Sigue sin cuentas, sin anuncios y sin rastreo: tus datos se quedan en tus dispositivos.
```

---

## Hindi — hi

```
अपने पैसों के बारे में पूछें (VITTORA PRO)
• अपने शब्दों में सवाल लिखें, जैसे "पिछले महीने बाहर खाने पर कितना खर्च हुआ?", और जवाब आपके अपने रिकॉर्ड से पाएँ। यह रिपोर्ट में मिलेगा
• Apple Intelligence के साथ यह सवाल पूछने के और भी तरीके समझता है। हर आँकड़ा आपके डिवाइस पर आपके ट्रांज़ैक्शन से गिना जाता है

पैसे बाँटें
• इस महीने की आमदनी के हर हिस्से को एक काम दें। बजट में "पैसे बाँटें" दिखाता है कि कितना बाँटने के लिए बाकी है, और हर कैटेगरी के लिए रकम तय करने देता है
• हर रकम उस कैटेगरी का मासिक बजट बन जाती है, और जो खर्च नहीं हुआ वह अगले महीने में जुड़ जाता है

शॉर्टकट्स से खर्च दर्ज करें
• नया "खर्च दर्ज करें" ऐक्शन: राशि, भुगतान पाने वाला, कैटेगरी, भुगतान का तरीका और नोट, Vittora खोले बिना। इसे Siri, ऐक्शन बटन, या फ़ोन से भुगतान करते ही चलने वाले ऑटोमेशन के साथ इस्तेमाल करें
• "संदेश से खर्च दर्ज करें" आपके बनाए शॉर्टकट्स ऑटोमेशन से बैंक, कार्ड या UPI भुगतान का अलर्ट लेता है और सिर्फ़ वही पैसा दर्ज करता है जो आपके खाते से गया है। Vittora खुद आपके संदेश कभी नहीं पढ़ता

अपने बैंक स्टेटमेंट इम्पोर्ट करें
• "लेन-देन इम्पोर्ट करें" अब OFX, QFX और QIF फ़ाइलें और बैंक से डाउनलोड होने वाले CSV स्टेटमेंट भी लेता है, दूसरे बजट ऐप के एक्सपोर्ट के साथ
• भारतीय बैंक स्टेटमेंट में UPI के लंबे विवरण छोटे होकर सिर्फ़ भुगतान पाने वाले का नाम रह जाते हैं

एक से ज़्यादा मुद्राएँ
• अगर आपके अकाउंट अलग-अलग मुद्राओं में हैं, तो डैशबोर्ड, नेट वर्थ और खर्च की रिपोर्ट अब उन्हें आपकी मुख्य मुद्रा में जोड़ती हैं
• सेटिंग्स › विनिमय दरें में दरें खुद डालें, या यूरोपियन सेंट्रल बैंक की रोज़ की दरें डाउनलोड करें। सिर्फ़ दरें डाउनलोड होती हैं; आपके बारे में कुछ नहीं भेजा जाता

आपके CA के लिए फ़ाइलिंग पैक (भारत, VITTORA PRO)
• टैक्स कैलकुलेटर से वित्त वर्ष की PDF निकालें: कैटेगरी के हिसाब से आय, आपकी घोषित कटौतियाँ, 80C, 80D, NPS, 80E, दान या किराए में काम आ सकने वाला खर्च, और पुरानी बनाम नई रिजीम का अनुमान
• यह आपके अपने रिकॉर्ड का सारांश है, जिस पर आप अपने CA से बात कर सकते हैं; यह टैक्स रिटर्न नहीं है

सुधार
• iPhone Duo के अंदर वाले डिस्प्ले और iPad mini पर ट्रांज़ैक्शन की पंक्तियों में अब नाम नहीं कटते और राशि टूटकर अगली लाइन में नहीं जाती
• iPad पर घुमाकर लैंडस्केप करने के बाद भी ट्रांज़ैक्शन में सूची और विवरण साथ-साथ दिखते हैं

अब भी कोई अकाउंट नहीं, कोई विज्ञापन नहीं, कोई ट्रैकिंग नहीं — आपका डेटा आपके डिवाइस पर ही रहता है।
```

---

## Mac

No Fixes, no Log Expense from Message, and no Siri, Action button or tap-to-pay
in the Shortcuts line. "On your device" becomes "on your Mac".

**English (en-US, en-IN)**

```
ASK ABOUT YOUR MONEY (VITTORA PRO)
• Type a question in your own words, such as "how much did I spend on dining last month?", and get the answer from your own records. Find it in Reports
• With Apple Intelligence it understands more ways of asking. Every figure is calculated from your transactions, on your Mac

ASSIGN MONEY
• Give this month's income a job. In Budgets, Assign Money shows what's ready to assign and lets you set an amount for each category
• Each amount becomes that category's monthly budget, and whatever you don't spend carries into next month

LOG EXPENSES WITH SHORTCUTS
• New Log Expense action in Shortcuts: amount, payee, category, how you paid and a note, without opening Vittora

IMPORT YOUR BANK STATEMENTS
• Import Transactions now takes OFX, QFX and QIF files and the CSV statements banks let you download, as well as exports from other budgeting apps
• Long UPI narrations on Indian bank statements are cut down to the payee's name

MORE THAN ONE CURRENCY
• If your accounts are in different currencies, the dashboard, net worth and spending reports now add them up in your main currency
• Enter rates yourself in Settings › Exchange Rates, or download the European Central Bank's daily rates. Only the rates are downloaded; nothing about you is sent

FILING PACK FOR YOUR CA (INDIA, VITTORA PRO)
• In the Tax Estimator, export a PDF of the financial year: income by category, the deductions you declared, spending that may support 80C, 80D, NPS, 80E, donations or rent, and the old vs new regime estimate
• It's a summary of your own records to discuss with your CA, not a tax return

Still no accounts, no ads, no tracking — your data stays on your devices.
```

**Spanish (es-MX)**

```
PREGUNTA SOBRE TU DINERO (VITTORA PRO)
• Escribe una pregunta con tus propias palabras, como "¿cuánto gasté en restaurantes el mes pasado?", y obtén la respuesta de tus propios registros. Está en Informes
• Con Apple Intelligence entiende más formas de preguntar. Cada cifra se calcula a partir de tus transacciones, en tu Mac

ASIGNAR DINERO
• Dale una tarea a cada parte de tus ingresos del mes. En Presupuestos, Asignar dinero muestra lo que está listo para asignar y te deja fijar un monto para cada categoría
• Cada monto se convierte en el presupuesto mensual de esa categoría, y lo que no gastes pasa al mes siguiente

REGISTRA GASTOS CON ATAJOS
• Nueva acción Registrar gasto en Atajos: monto, beneficiario, categoría, cómo pagaste y una nota, sin abrir Vittora

IMPORTA TUS ESTADOS DE CUENTA
• Importar transacciones ahora acepta archivos OFX, QFX y QIF y los estados de cuenta en CSV que descargas de tu banco, además de las exportaciones de otras apps de presupuesto
• Las descripciones largas de UPI en los estados de cuenta de bancos de la India se reducen al nombre del beneficiario

MÁS DE UNA MONEDA
• Si tus cuentas están en distintas monedas, el panel, el patrimonio neto y los informes de gastos ahora las suman en tu moneda principal
• Escribe tú mismo los tipos de cambio en Ajustes › Tipos de cambio, o descarga los tipos diarios del Banco Central Europeo. Solo se descargan los tipos; no se envía nada sobre ti

PAQUETE PARA TU CONTADOR (INDIA, VITTORA PRO)
• En el Estimador fiscal, exporta un PDF del año fiscal: ingresos por categoría, las deducciones que declaraste, los gastos que pueden respaldar 80C, 80D, NPS, 80E, donativos o renta, y la estimación del régimen antiguo frente al nuevo
• Es un resumen de tus propios registros para revisar con tu contador, no una declaración de impuestos

Sigue sin cuentas, sin anuncios y sin rastreo: tus datos se quedan en tus dispositivos.
```

**Hindi (hi)**

```
अपने पैसों के बारे में पूछें (VITTORA PRO)
• अपने शब्दों में सवाल लिखें, जैसे "पिछले महीने बाहर खाने पर कितना खर्च हुआ?", और जवाब आपके अपने रिकॉर्ड से पाएँ। यह रिपोर्ट में मिलेगा
• Apple Intelligence के साथ यह सवाल पूछने के और भी तरीके समझता है। हर आँकड़ा आपके Mac पर आपके ट्रांज़ैक्शन से गिना जाता है

पैसे बाँटें
• इस महीने की आमदनी के हर हिस्से को एक काम दें। बजट में "पैसे बाँटें" दिखाता है कि कितना बाँटने के लिए बाकी है, और हर कैटेगरी के लिए रकम तय करने देता है
• हर रकम उस कैटेगरी का मासिक बजट बन जाती है, और जो खर्च नहीं हुआ वह अगले महीने में जुड़ जाता है

शॉर्टकट्स से खर्च दर्ज करें
• शॉर्टकट्स में नया "खर्च दर्ज करें" ऐक्शन: राशि, भुगतान पाने वाला, कैटेगरी, भुगतान का तरीका और नोट, Vittora खोले बिना

अपने बैंक स्टेटमेंट इम्पोर्ट करें
• "लेन-देन इम्पोर्ट करें" अब OFX, QFX और QIF फ़ाइलें और बैंक से डाउनलोड होने वाले CSV स्टेटमेंट भी लेता है, दूसरे बजट ऐप के एक्सपोर्ट के साथ
• भारतीय बैंक स्टेटमेंट में UPI के लंबे विवरण छोटे होकर सिर्फ़ भुगतान पाने वाले का नाम रह जाते हैं

एक से ज़्यादा मुद्राएँ
• अगर आपके अकाउंट अलग-अलग मुद्राओं में हैं, तो डैशबोर्ड, नेट वर्थ और खर्च की रिपोर्ट अब उन्हें आपकी मुख्य मुद्रा में जोड़ती हैं
• सेटिंग्स › विनिमय दरें में दरें खुद डालें, या यूरोपियन सेंट्रल बैंक की रोज़ की दरें डाउनलोड करें। सिर्फ़ दरें डाउनलोड होती हैं; आपके बारे में कुछ नहीं भेजा जाता

आपके CA के लिए फ़ाइलिंग पैक (भारत, VITTORA PRO)
• टैक्स कैलकुलेटर से वित्त वर्ष की PDF निकालें: कैटेगरी के हिसाब से आय, आपकी घोषित कटौतियाँ, 80C, 80D, NPS, 80E, दान या किराए में काम आ सकने वाला खर्च, और पुरानी बनाम नई रिजीम का अनुमान
• यह आपके अपने रिकॉर्ड का सारांश है, जिस पर आप अपने CA से बात कर सकते हैं; यह टैक्स रिटर्न नहीं है

अब भी कोई अकाउंट नहीं, कोई विज्ञापन नहीं, कोई ट्रैकिंग नहीं — आपका डेटा आपके डिवाइस पर ही रहता है।
```

---

## Notes

- Limit is 4000 characters per locale; counts are in the PR description.
- Terminology follows the shipped catalogue: *Pregunta sobre tu dinero /
  अपने पैसों के बारे में पूछें*, *Asignar dinero / पैसे बाँटें*, *Listo para
  asignar / बाँटने के लिए बाकी*, *Tipos de cambio / विनिमय दरें*, *Importar
  transacciones / लेन-देन इम्पोर्ट करें*, *Registrar gasto / खर्च दर्ज करें*,
  *Estimador fiscal / टैक्स कैलकुलेटर*, *Paquete para tu contador*.
- Fixes are #315; it merged after the v1.8.1 tag, so it ships here.
