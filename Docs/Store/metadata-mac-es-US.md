# App Store Metadata — macOS platform tab, es-US (Spanish)

**Refreshed 2026-12-09 for 1.9.0.** Promotional text rewritten for 1.9.0; PDF and Excel added to the statement-import line (#335); Apple Vision Pro added to the device list (the Mac tab: to the closing cross-sell line). Lines trimmed to fit where the additions pushed past 4000. The visionOS tab is `metadata-visionos.md`.

**Refreshed 2026-12-05 for 1.8.2.** Same additions as the Mac en-US tab, with the catalogue's own names (Pregunta sobre tu dinero, Asignar dinero, Registrar gasto). Plaid no longer named. No Action button, tap-to-pay or payment-alert triggers (iPhone only).

**Refreshed 2026-10-06 for 1.8.0 (build 13).** Promotional text and Description now cover the 1.8.0 feature set: tax estimates for five countries, household sharing, sinking funds, sub-categories, the financial health score, spending outlook and what-if, net worth over time, the unusual-spending and budget insights, on-device category suggestions and the Apple Intelligence month summary. AI is named only for those last two ("on supported devices"); the health score, outlook and insights are rules-based. Vittora Pro is named only where a feature is Pro, and household sharing is free. Apple Wallet import is not mentioned (ships dark). **Mac:** Live Activities, the interactive widget, Watch voice entry and multi-page scanning are iOS-only and are not claimed. **Corrected 2026-10-10:** the copy no longer says household invitations are accepted only on iPhone or iPad. That was wrong: `HouseholdShareAcceptance.swift` has a macOS branch (`NSApplicationDelegate`) since #290, and the Mac build carries `CKSharingSupported` and the CloudKit entitlement.

The macOS tab for the **Spanish (Mexico)** / `es-MX` localization, which is what
serves Spanish-speaking users in the US storefront. `metadata-mac-en-US.md` is
the same tab in English; `metadata-es-US.md` is the **iOS/iPadOS** tab in
Spanish. All three are separate fields in App Store Connect.

Neutral Latin American Spanish, matching the in-app translations shipped in 1.5
(L2) and natively reviewed on 2026-08-02. Terminology follows the in-app
catalogue so the listing and the app agree: *saldo*, *presupuesto*, *meta de
ahorro*, *patrimonio neto*, *deuda*, *beneficiario*, *monto*, *impuestos*.

Price tier stays Free but the app offers in-app purchases from 1.7.0
(DEC-013/014/015); Vittora Pro may now be described. The "no ads, no
trackers, no accounts, no data selling" claims remain true and must be kept.

**What the Mac build must NOT claim** (same target audit as
`metadata-mac-en-US.md`): the Apple Watch app, complications, Smart Stack, Home
Screen / Lock Screen / StandBy widgets, or camera receipt scanning —
`ReceiptScannerView` gates `VisionKit` behind `#if os(iOS)` and the Mac gets a
file-import fallback instead.

**What it may claim, verified present and unguarded on macOS:** Siri /
Shortcuts, Handoff, Spotlight, PDF export, every report, Year in Review, and
full keyboard navigation.

---

## App Name (30 max — 28, same record as iOS)

```
Vittora: Finanzas Personales
```

## Subtitle (30 max — 28)

```
Tu dinero, privado en tu Mac
```

## Promotional Text (170 max — 169)

```
Nuevo en 1.9.0 en tu Mac: importa estados de cuenta en PDF o Excel y divide gastos en varias monedas. Vittora ya está también en Apple Vision Pro. Sin conectar tu banco.
```

## Description (4000 max — 3990)

```
Vittora es la app de finanzas personales que nunca te pide la contraseña de tu banco.

Sin conexión bancaria y sin servicios externos leyendo tus estados de cuenta. Tú registras lo que gastas y todo se queda en tu iCloud privado: cifrado, sincronizado con tu iPhone y iPad, y totalmente funcional sin internet.

HECHA PARA LA MAC
• Navegación completa con el teclado: recorre cada pantalla y formulario sin tocar el mouse
• Una ventana de Mac de verdad, del tamaño que tú quieras, no una app de teléfono estirada
• Desbloquea con Touch ID o tu contraseña, y adjunta recibos desde el Finder

REGISTRA CADA MONTO
• Anota gastos, ingresos y transferencias en segundos
• Categorías y subcategorías sugeridas según tu historial, en tu Mac; beneficiarios y cuentas
• Importa estados de cuenta (PDF, Excel, OFX, QFX, QIF o CSV) y exportaciones de otras apps de presupuesto
• Cuentas en varias monedas, sumadas en tu moneda principal
• Busca en todo tu historial y exporta CSV cuando quieras

PREGUNTA SOBRE TU DINERO
• Pregunta con tus palabras: «¿cuánto gasté en restaurantes el mes pasado?»
• Cada cifra sale de tus propios registros; con Apple Intelligence en las Mac compatibles entiende más formas de preguntar

CONTINÚA EN OTRO DISPOSITIVO
• Empieza una transacción en el iPhone y termínala en la Mac
• Encuentra cualquier transacción desde Spotlight
• Registrar gasto en Atajos, y pregúntale a Siri cuánto gastaste

PRESUPUESTOS QUE TE SIGUEN EL PASO
• Presupuestos semanales, mensuales, trimestrales o anuales por categoría
• Avisos por color antes de pasarte, no después
• Asignar dinero reparte los ingresos del mes por categoría; lo que no gastes pasa al siguiente
• Hogar compartido por iCloud: presupuestos en común, gasto por miembro y control de quién edita

METAS DE AHORRO Y FONDOS COMPARTIDOS
• Define objetivos, mira avanzar el progreso y usa una misma cuenta para varias metas

INFORMES QUE EXPLICAN TU DINERO
• Salud financiera y una perspectiva de gastos con escenarios de «qué pasaría si»
• Patrimonio neto en el tiempo, pronóstico de flujo de efectivo y resumen anual
• Resumen del mes en palabras sencillas, por Apple Intelligence en las Mac compatibles
• Alertas de gastos inusuales y sugerencias de presupuesto según tus registros
• Desglose por categoría, 50/30/20, fondo de emergencia, auditoría de suscripciones, informes personalizados y PDF

TU AÑO EN RESUMEN
• Total gastado, categorías principales, mes más alto y logros, para compartir como imagen sin montos

IMPUESTOS PARA CINCO PAÍSES
• Estados Unidos, Reino Unido, Canadá, Australia e India
• Margen en 401(k), IRA y HSA; estimaciones educativas, calculadas en tu Mac

PRESTA Y DIVIDE
• Registra lo que prestaste o pediste prestado, y divide gastos de grupo para ver quién debe a quién

RECURRENTES, RESUELTO
• Sueldo, renta, suscripciones: configúralos una vez y Vittora los registra, con recordatorios

PRIVADA POR DISEÑO
• Funciona sin internet; la sincronización es opcional y solo por tu iCloud personal
• Sin anuncios, sin rastreadores, sin analíticas vendidas a nadie
• Borra todos tus datos cuando quieras

ACCESIBILIDAD
• VoiceOver, texto dinámico y contraste en toda la app; tema negro y colores de acento

Vittora es gratis, en todos tus dispositivos.

Tus registros, tus gastos compartidos, el hogar compartido, la sincronización con iCloud y la exportación a CSV siguen siendo gratis, siempre. Vittora Pro es una mejora opcional que desbloquea Pregunta sobre tu dinero y el análisis de futuro: estimaciones fiscales y comparación de regímenes, salud financiera, perspectiva de gastos, pronóstico de flujo de efectivo, auditoría de suscripciones, 50/30/20, fondo de emergencia, informes personalizados con PDF y escaneo de recibos ilimitado. Sin Pro tienes cinco escaneos al mes, y todo lo que creaste sigue siendo tuyo.

Vittora Pro está disponible por mes, por año con 7 días de prueba gratis, o como compra única Lifetime.

También disponible para iPhone, iPad, Apple Watch y Apple Vision Pro.
```

## Keywords (100 max)

```
presupuesto,gastos,finanzas personales,ahorro,dinero,control de gastos,recibos,deudas
```

## URLs (unchanged)

- Support URL: `https://www.vittora.app/support`
- Marketing URL: `https://www.vittora.app`
- Privacy Policy URL: `https://www.vittora.app/privacy`

## What's New

Use the Spanish Mac section of `WHATS_NEW_1.9.0.md`.

---

## Notes for whoever publishes this

- **Not a translation of the English Mac file.** Written against the same
  verified Mac feature set, but the section headings and phrasing follow the
  Spanish in-app terminology so the listing and the app agree.
- **The closing line does the cross-sell.** Naming iPhone, iPad and Apple Watch
  recovers the Watch story without claiming it runs on the Mac — this is a
  universal purchase, so a Mac buyer already owns the iOS app.
- Touch ID wording says "o tu contraseña" deliberately: plenty of Macs have no
  Touch ID sensor, and `LocalAuthentication` falls back to the password there.
- **Screenshots** are the 1.8.2 gallery in `Marketing/AppStore/` (beside the repo): mac-es. Regenerate with the scripts in `Scripts/store/` — see `Docs/Store/screenshots/README.md`.
