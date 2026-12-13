# App Store Metadata — macOS platform tab, hi (Hindi)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Same additions as the Mac en-IN tab, worded as on the iOS hi tab (अपने पैसों के बारे में पूछें, पैसे बाँटें, शॉर्टकट्स में खर्च दर्ज करें, बैंक स्टेटमेंट, कई मुद्राएँ, CA फ़ाइलिंग पैक). No Action button, tap-to-pay or payment-alert triggers (iPhone only). Existing lines tightened to fit.

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark). **Mac:** Live Activities, the interactive widget, Watch voice entry and multi-page scanning are iOS-only and are not claimed. **Corrected 2026-10-10:** the copy no longer says household invitations are accepted only on iPhone or iPad. That was wrong: `HouseholdShareAcceptance.swift` has a macOS branch (`NSApplicationDelegate`) since #290, and the Mac build carries `CKSharingSupported` and the CloudKit entitlement.

The macOS tab for the **Hindi** localization. `metadata-hi.md` is the
iOS/iPadOS tab in Hindi; `metadata-mac-en-IN.md` is the same macOS tab in
English for the India storefront.

Terminology follows the in-app catalogue, same as `metadata-hi.md`: *बजट*,
*बचत*, *कैटेगरी*, *पेयी*, *उधार*, *खर्च*, *आय*, *ट्रांज़ैक्शन*, *राशि*,
*टैक्स*, *नेट वर्थ*, *आपातकालीन फंड*, *साल की समीक्षा*.

Price tier stays Free but the app offers in-app purchases from 1.7.0
(DEC-013/014/015); Vittora Pro may now be described. The "no ads, no
trackers, no accounts, no data selling" claims remain true and must be kept.

**What the Mac build must NOT claim** (same target audit as
`metadata-mac-en-US.md`): the Apple Watch app, complications, Smart Stack, Home
Screen / Lock Screen / StandBy widgets, or camera receipt scanning —
`ReceiptScannerView` gates `VisionKit` behind `#if os(iOS)` and the Mac gets a
file-import fallback instead. The Hindi iOS description claims all of those, so
they had to be removed here rather than translated across.

**What it may claim, verified present and unguarded on macOS:** the India tax
estimator and compliance tips, Siri / Shortcuts, Handoff, Spotlight, PDF
export, every report, Year in Review, and full keyboard navigation.

> **Needs a native read before publishing**, same as `metadata-hi.md`. New
> marketing copy, not covered by the 2026-08-02 in-app string review.

---

## App Name (30 max)

```
Vittora: पर्सनल फाइनेंस
```

## Subtitle (30 max)

```
Mac पर बजट, टैक्स और खर्च
```

## Promotional Text (170 max — 165)

```
1.9.0 में नया, आपके Mac पर: PDF और Excel स्टेटमेंट इम्पोर्ट, और व्यावसायिक खर्चों पर चुकाया GST तिमाही के हिसाब से। अब Apple Vision Pro पर भी। कोई बैंक लिंकिंग नहीं।
```

## Description (4000 max — 3856)

```
Vittora वह पर्सनल फाइनेंस ऐप है जो आपसे कभी बैंक का पासवर्ड या OTP नहीं माँगती।

कोई बैंक लिंकिंग नहीं। कोई अकाउंट एग्रीगेटर आपके स्टेटमेंट नहीं पढ़ता। आप जो खर्च करते हैं वह आप दर्ज करते हैं, और सब कुछ आपके निजी iCloud में रहता है — एन्क्रिप्टेड, आपके iPhone और iPad के साथ सिंक, और ऑफ़लाइन भी पूरी तरह काम करता है।

Mac के लिए बनाई गई
• पूरा कीबोर्ड नेविगेशन — माउस छुए बिना हर स्क्रीन और फ़ॉर्म में चलें
• एक असली Mac विंडो, जिस आकार में आप चाहें — खींची हुई फ़ोन ऐप नहीं
• Touch ID या अपने पासवर्ड से अनलॉक करें, और Finder से रसीदें जोड़ें

हर रुपया ट्रैक करें
• सेकंडों में खर्च, आय और ट्रांसफ़र दर्ज करें — UPI, कार्ड या कैश
• कैटेगरी सुझाव जो आपकी अपनी हिस्ट्री से सीखते हैं, आपके Mac पर ही
• बैंक स्टेटमेंट इम्पोर्ट करें (PDF, Excel, OFX, QIF या CSV); UPI के लंबे विवरण पेयी के नाम में बदल जाते हैं
• कई मुद्राओं के अकाउंट, आपकी मुख्य मुद्रा में जोड़कर
• अपनी पूरी हिस्ट्री तुरंत खोजें, और कभी भी CSV एक्सपोर्ट करें

अपने पैसों के बारे में पूछें
• अपने शब्दों में पूछें: "पिछले महीने बाहर खाने पर कितना खर्च हुआ?"
• हर आँकड़ा आपके अपने रिकॉर्ड से; समर्थित Mac पर Apple Intelligence के साथ और तरह के सवाल भी समझता है

भारत का टैक्स, आपके लिए हिसाब लगाया हुआ
• FY 2026-27 के नियमों के साथ पुराने और नए रिजीम की तुलना (अमेरिका, UK, कनाडा और ऑस्ट्रेलिया के अनुमान भी)
• 80C, 80CCD(1B) के तहत NPS और 80CCD(2) के तहत नियोक्ता NPS, 80D — माता-पिता और सीनियर दरों सहित, HRA, स्टैंडर्ड डिडक्शन, सेस और मार्जिनल रिलीफ़ के साथ सरचार्ज
• आपके CA के लिए फ़ाइलिंग पैक: साल की आय, घोषित कटौतियाँ, उनसे जुड़ा खर्च और रिजीम तुलना, एक PDF में
• अक्सर छूटने वाले नियमों पर चेतावनी: 269ST कैश लिमिट, 40A(3), कैश जमा, GST थ्रेशोल्ड और किराए पर 194-IB TDS

बजट जो आपके साथ चले
• हर कैटेगरी के लिए साप्ताहिक, मासिक, तिमाही या सालाना बजट
• खर्च बढ़ने से पहले रंगों में चेतावनी, बाद में नहीं
• पैसे बाँटें: इस महीने की आमदनी हर कैटेगरी को सौंपें; जो खर्च नहीं हुआ वह अगले महीने में जुड़ जाता है
• घर के साथ साझा बजट: iCloud से परिवार के साथ, हर सदस्य का खर्च देखें और चुनें कि कौन बदलाव करे

बचत लक्ष्य और सिंकिंग फ़ंड
• लक्ष्य तय करें, योगदान ट्रैक करें, प्रगति रिंग भरते देखें

रिपोर्ट जो आपका पैसा समझाएँ
• वित्तीय स्वास्थ्य स्कोर, और "क्या हो अगर" परिदृश्यों के साथ खर्च आउटलुक
• समय के साथ नेट वर्थ, कैश फ़्लो पूर्वानुमान और सालाना सारांश
• मासिक अवलोकन का आसान सारांश, समर्थित Mac पर Apple Intelligence से
• असामान्य खर्च की चेतावनी और बजट सुझाव, सिर्फ़ आपके अपने रिकॉर्ड से
• कैटेगरी ब्रेकडाउन, 50/30/20, आपातकालीन फंड, सब्सक्रिप्शन ऑडिट, कस्टम रिपोर्ट और PDF एक्सपोर्ट

आपके साल की समीक्षा
• कुल खर्च, मुख्य कैटेगरी, सबसे बड़ा महीना और उपलब्धियाँ, इमेज के रूप में शेयर करें — राशि डिफ़ॉल्ट रूप से छिपी रहती है

कहीं भी जारी रखें
• iPhone से Handoff, Spotlight खोज, Siri से खर्च पूछें, और शॉर्टकट्स में "खर्च दर्ज करें"

स्प्लिट और सेटल
• दिया या लिया हुआ पैसा ट्रैक करें, और ग्रुप के खर्च बाँटें

आवर्ती खर्च, सँभाले हुए
• सैलरी, किराया, सब्सक्रिप्शन — एक बार सेट करें, Vittora समय पर दर्ज करेगी

निजता, डिज़ाइन से
• पूरी तरह ऑफ़लाइन काम करती है; सिंक वैकल्पिक है और सिर्फ़ आपके निजी iCloud से होता है
• कोई विज्ञापन नहीं, कोई ट्रैकर नहीं, किसी को बेचा गया कोई एनालिटिक्स नहीं
• अपना सारा डेटा जब चाहें मिटाएँ

हिंदी, अंग्रेज़ी और स्पैनिश में, पूरे ऐप में VoiceOver, डायनामिक टाइप और कंट्रास्ट पर व्यापक काम के साथ। Vittora मुफ़्त है, हर डिवाइस पर।

आपके रिकॉर्ड, आपके स्प्लिट, घर के साथ साझा बजट, iCloud सिंक और CSV एक्सपोर्ट हमेशा मुफ़्त रहेंगे। Vittora Pro एक वैकल्पिक अपग्रेड है जो अनलॉक करता है: अपने पैसों के बारे में पूछें, टैक्स अनुमान, रिजीम तुलना और CA फ़ाइलिंग पैक, वित्तीय स्वास्थ्य स्कोर, खर्च आउटलुक, कैश फ़्लो पूर्वानुमान, सब्सक्रिप्शन ऑडिट, 50/30/20, आपातकालीन फंड ट्रैकर, कस्टम रिपोर्ट और असीमित रसीद स्कैनिंग (बिना Pro के महीने में पाँच)। आपने जो बनाया है वह आपका ही रहता है।

Vittora Pro मासिक, वार्षिक (7 दिन मुफ़्त ट्रायल के साथ), या एक बार की Lifetime खरीद के रूप में उपलब्ध है।

iPhone, iPad, Apple Watch और Apple Vision Pro के लिए भी उपलब्ध।
```

## Keywords (100 max)

```
बजट,खर्च,फाइनेंस,बचत,पैसा,टैक्स,80c,आयकर,खर्च ट्रैकर,पर्सनल फाइनेंस
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the Hindi Mac section of `WHATS_NEW_1.9.0.md`.

---

## Notes for whoever publishes this

- **This is not a translation of `metadata-hi.md`.** The Hindi iOS description
  claims the Watch app, complications and widgets, none of which exist on the
  Mac. Those sections are removed here, not reworded, and a Mac-specific
  section replaces them.
- **The closing line does the cross-sell.** Naming iPhone, iPad and Apple Watch
  recovers the Watch story without claiming it runs on the Mac — this is a
  universal purchase, so a Mac buyer already owns the iOS app.
- Touch ID wording says "या अपने पासवर्ड से" deliberately: plenty of Macs have
  no Touch ID sensor, and `LocalAuthentication` falls back to the password.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): mac-hi. Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
