# Changelog

## [0.1.1](https://github.com/JesusGonzalezA/savia/compare/savia-v0.1.0...savia-v0.1.1) (2026-12-29)


### Features

* **adapters:** FakeLocationGeocoder determinista y tests de búsqueda/offline ([e5b07d4](https://github.com/JesusGonzalezA/savia/commit/e5b07d473577f6cd7d043d1807daa7855d16084c))
* **adapters:** GeminiPlantDoctor, FakePlantDoctor y DiagnosisModel en SwiftData ([7c3ab36](https://github.com/JesusGonzalezA/savia/commit/7c3ab360374f5880c7a6ff3ac25d0f0b3b10c12f))
* **adapters:** Open-Meteo min/max, AppleLocationGeocoder y CoreLocationProvider ([9f2ff7b](https://github.com/JesusGonzalezA/savia/commit/9f2ff7bd806eb321fb7ea9ec54f716b000971a7b))
* **adapters:** Open-Meteo, KeychainSecretStore, fakes E2E y tests en CI ([342efac](https://github.com/JesusGonzalezA/savia/commit/342efac45d81054fd08e658dc9caed5fb43bd180))
* **adapters:** persistencia SwiftData ([#21](https://github.com/JesusGonzalezA/savia/issues/21)), notificaciones locales y FakeWeatherProvider ([72d46cd](https://github.com/JesusGonzalezA/savia/commit/72d46cde6121185d61b5f7cfeaaaf283f899f15f))
* **adapters:** Pl@ntNet y Gemini con privacidad estricta y caché por especie (@REQ-041 @REQ-045 @REQ-052) ([13d128c](https://github.com/JesusGonzalezA/savia/commit/13d128c9916b929be8c58645a8e607f4d3e25881))
* **advice:** collapse grouped advice, add quick move & swipe-done, show frost temp, fix winter sunburn ([dd969d1](https://github.com/JesusGonzalezA/savia/commit/dd969d1a7ee7aa90ac56a69b80b47edb64ad87d5))
* **app:** add Savia 1024x1024 AppIcon, AccentColor, LaunchBackground, and complete iOS metadata ([8d121d0](https://github.com/JesusGonzalezA/savia/commit/8d121d01bcae66e88368509181d213ddff327b0d))
* **calendar:** show past completed waterings alongside upcoming schedule ([c36e52c](https://github.com/JesusGonzalezA/savia/commit/c36e52c5cf9e167492c81c26a59693885128800f))
* cámara con escáner, errores claros y validación de claves IA, catálogo local y calendario de riego ([a6d0879](https://github.com/JesusGonzalezA/savia/commit/a6d0879e08b20b815ee34d28b910180b26fcbf13))
* **diseno:** tokens Botánica cálida, librería de componentes y flujo guiado de doctor ([bdaab65](https://github.com/JesusGonzalezA/savia/commit/bdaab65877bfa8b8910619ab49425ec2835bb771))
* **doctor:** guided single-session multi-shot camera with live instructions, filmstrip, preview, and retake ([5d84318](https://github.com/JesusGonzalezA/savia/commit/5d84318fab4b7d0d2da84ab2c994393fe437fd5b))
* **domain:** motor de riego M4 (ET0 y lluvia) y consejos de ambiente M6 ([43fb09f](https://github.com/JesusGonzalezA/savia/commit/43fb09f29bc5513ea095c4ac13acef46d382133e))
* **domain:** necesidades por especie, aviso al mover planta, CurrentLocationProvider y backup JSON ([931e444](https://github.com/JesusGonzalezA/savia/commit/931e4440aacd722e51ceaee8838f9a23a95699df))
* **domain:** paquete Swift 6 puro con reglas M2 de casa, privacidad de ubicación y estancias ([3ea31e4](https://github.com/JesusGonzalezA/savia/commit/3ea31e4cc365f16a13fd42d6d375a8c1bb91c4af))
* **domain:** photoData en Plant y updatePlant en GardenRepository (@REQ-046 @REQ-052) ([8fcbd5e](https://github.com/JesusGonzalezA/savia/commit/8fcbd5e2a56300f1b9ab8dd4025704ba4939c6e9))
* **domain:** plan de riego diario M4, fechas en Plant y puerto NotificationScheduler ([4e00e85](https://github.com/JesusGonzalezA/savia/commit/4e00e85c91452deb23725273b36538a03a5949f8))
* **domain:** reglas M3 de plantas, privacidad EXIF en JPEG, identificación y borrado de estancias ([a9e671a](https://github.com/JesusGonzalezA/savia/commit/a9e671ad0d4e4bab339735c46207112cf4cdb76c))
* **domain:** reglas M5 de doctor de plantas en 4 pasos y seguimientos (@REQ-120..122) ([7670d64](https://github.com/JesusGonzalezA/savia/commit/7670d64bdedeba6a971b0649cbcbb11325d5f293))
* **domain:** resúmenes, textos de ayuda de luz, updateRoom y puerto LocationGeocoder ([40179c0](https://github.com/JesusGonzalezA/savia/commit/40179c0ad2918f2e04bc7ec50e64c5febd42cbca))
* gemini-flash-latest, bomba frío/calor, toldo retráctil, tamaño/plato, sustrato, abono y mejoras de calendario ([fb6ea52](https://github.com/JesusGonzalezA/savia/commit/fb6ea5236f097b8a63fd7272c4e500f498a06914))
* **ios:** librería SwiftUI DesignSystem (Botánica cálida), PrivacyInfo y esqueleto XcodeGen (closes [#10](https://github.com/JesusGonzalezA/savia/issues/10)) ([3102ac2](https://github.com/JesusGonzalezA/savia/commit/3102ac2a698cea4c071b94664daf30e59ed2df50))
* **ios:** M3 completo (plantas, identificación, cuidados, búsqueda) y suite E2E 5/5 en verde ([2a357c2](https://github.com/JesusGonzalezA/savia/commit/2a357c2b94f1014a03cc17aec6b0dcfb19111fb2))
* **ios:** M4 pantalla Hoy, lluvia, recordatorios en Ajustes y suite E2E 8/8 en verde ([1321926](https://github.com/JesusGonzalezA/savia/commit/1321926fa5af22220e197703e96627d71729df21))
* **ios:** M5 flujo Doctor 4 pasos, seguimiento en Hoy y suite E2E 9/9 en verde ([eaf276a](https://github.com/JesusGonzalezA/savia/commit/eaf276af6890bd24690106beb9c768be2c421381))
* **ios:** M6 ambiente y reubicación, PhotosPicker, exportar/borrar datos, privacidad RGPD y v0.2.0 ([fa2e674](https://github.com/JesusGonzalezA/savia/commit/fa2e674dce399a1a108a79751755ed5a2cb958b7))
* **ios:** paquete Features M2 (casa, estancias y claves IA) y tests E2E ([07452ba](https://github.com/JesusGonzalezA/savia/commit/07452bad0ec769d41a91f653669019831fcea3c6))
* orientación por brújula, luz calculada, climatización activa y exposición por planta ([6b807b3](https://github.com/JesusGonzalezA/savia/commit/6b807b3b0532ecd060809c6e2d79594cfa2fdb16))
* **scanner:** add plant pokedex, room fit, wishlist, habitat info, and rotating wheel dock ([73a5a78](https://github.com/JesusGonzalezA/savia/commit/73a5a786b6fc54c88d70060279adebebe48321a6))
* **ui:** add Arroyo Flotante dock, flowing water headers, hydration waves, and collectible 2-col Pokedex ([ca27701](https://github.com/JesusGonzalezA/savia/commit/ca2770133bffc4ae30b6505757eb5f27a40314d6))
* **ui:** botanical wheel navigation, swipe tabs, seamless soil, and plant dossier grid ([aa53022](https://github.com/JesusGonzalezA/savia/commit/aa530226a5579e9154cfeeca74e384ad240fd4d7))
* **ui:** cámara AVFoundation ultrarrápida, diseño táctil tipo Duolingo, atmósfera estacional y fase lunar ([edb4d1e](https://github.com/JesusGonzalezA/savia/commit/edb4d1e81c84bbd00d6b70b89def9b775f75ddcf))
* **ui:** clean editorial headers, thumb-zone Scan FAB, remove Galería clutter, and expand catalog to 109 species ([83a5d26](https://github.com/JesusGonzalezA/savia/commit/83a5d26221da2bb639fd77639b846d5284685ce9))
* **ui:** integrate illustrated Kyoto seasons, Monsti sprites, soil ground, and direct onboarding ([cc2e57e](https://github.com/JesusGonzalezA/savia/commit/cc2e57ea64ad789ec2f57d953e7714b1074d4165))
* **watering,ai:** fix scheduled notifications & Gemini 503 fallback, add bulk review and Bayesian adaptive watering ([b3d10e6](https://github.com/JesusGonzalezA/savia/commit/b3d10e6622a96a4f6e0a37b9bc9753913f4a47c6))
* **watering:** allow viewing, editing, deleting, and undoing watering history per plant ([19fba51](https://github.com/JesusGonzalezA/savia/commit/19fba514ed4c238b0fd6f76c9cb2064e87e334ad))


### Bug Fixes

* **adapters:** declarar plataformas mínimas iOS 18 y macOS 15 en Package.swift ([c50ce9e](https://github.com/JesusGonzalezA/savia/commit/c50ce9e9f78da397c97fa53c72ed70997d37ce28))
* **adapters:** importar FoundationNetworking en AdaptersTests para Linux ([cbe2e65](https://github.com/JesusGonzalezA/savia/commit/cbe2e652956b7679ffcd04539fc62208ba17b9a8))
* **camera,perf:** respect safe area for camera controls and speed up cold app launch ([5a1c1b9](https://github.com/JesusGonzalezA/savia/commit/5a1c1b99f150fc6eceba32aa52f6ebec2fd49f11))
* **domain:** usar Date() en DiagnosisRecord para compatibilidad macOS 10.13+ ([340601a](https://github.com/JesusGonzalezA/savia/commit/340601a41296dcbb45337f92cdfebfa0530c8996))
* **ui:** blend sky-to-soil transition organically and refine leaf action button ([4b28c45](https://github.com/JesusGonzalezA/savia/commit/4b28c45d94b106a65e9c76a42c86e3ece69e42e5))
* **ui:** pin soil ground top alignment across Today and Calendar views ([9112057](https://github.com/JesusGonzalezA/savia/commit/9112057cd76c4202fa77f2c4157e710e9759d1af))


### Performance Improvements

* **ui:** eliminate keyboard lag in room/plant forms and allow adding plants from each room ([f1d53f0](https://github.com/JesusGonzalezA/savia/commit/f1d53f0b93d1f936e543ea561848285ad89517dd))
