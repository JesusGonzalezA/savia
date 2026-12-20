---
name: revision
description: Auditar un PR o conjunto de cambios de Savia en 4 ejes: seguridad y privacidad (OWASP MASVS), accesibilidad AA, rendimiento, y simplicidad/DesignSystem. Usar antes de abrir o aprobar un PR.
---

Revisa los cambios completos (diff) y reporta hallazgos concretos con archivo y línea, clasificados en **Bloqueante** o **Sugerencia**. No cierres la revisión hasta evaluar los 4 ejes.

## Eje 1: Seguridad y privacidad (OWASP MASVS)

- **Secretos**: cero API keys, tokens o credenciales en código, tests, fixtures, Info.plist o logs. Solo Llavero (app) o GitHub Secrets (CI).
- **Ubicación**: coordenadas redondeadas a ~1 km (2 decimales) antes de salir del dispositivo; permiso CoreLocation solo *"mientras se usa"*; nunca enviada a Gemini ni a Pl@ntNet.
- **Fotos**: metadatos EXIF/GPS eliminados antes de enviar imágenes a servicios externos.
- **Datos y red**: HTTPS estricto, manejo seguro de errores sin filtrar datos sensibles en logs (`os.Logger` con privacidad explícita).

## Eje 2: Accesibilidad AA

- **VoiceOver**: todos los botones, iconos informativos y tarjetas tienen etiquetas/valores claros; controles decorativos ocultos a accesibilidad.
- **Dynamic Type**: fuentes escalables de `DesignSystem`, sin alturas fijas que trunquen texto en tamaños accesibles.
- **Contraste y color**: contraste AA (4.5:1 texto normal, 3:1 grande/gráficos) en modo claro y oscuro; ningún estado depende solo del color.
- **Áreas táctiles**: todo control interactivo tiene al menos 44 × 44 pt.

## Eje 3: Rendimiento

- Sin trabajo pesado (red, decodificación de imágenes, cálculos largos) en el `MainActor`.
- Concurrencia Swift 6 limpia (`async/await`, `Sendable`), sin retenciones cíclicas ni recargas innecesarias de vistas SwiftUI.
- Listas con `LazyVStack`/`List` y redimensionado de imágenes antes de procesarlas o mostrarlas en miniatura.

## Eje 4: Simplicidad, tests y `DesignSystem`

- **Trazabilidad BDD/TDD**: issue enlazado, `.feature` actualizado si cambia comportamiento, y tests de dominio/E2E cubriendo el cambio (sin unitarios frágiles).
- **Simplicidad**: YAGNI, funciones pequeñas, `Domain` sin imports de Apple (`SwiftUI`/`UIKit`/`CoreLocation`).
- **`DesignSystem`**: cero colores, radios, espaciados o fuentes hardcodeados en `Features`; todo sale de `DesignSystem` y `docs/diseno/tokens.json`.

## Criterio de salida

Entrega un resumen por eje indicando **OK** o la lista de hallazgos (**Bloqueante** / **Sugerencia**) con ruta, línea y corrección recomendada.
