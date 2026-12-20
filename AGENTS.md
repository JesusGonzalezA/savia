# Savia — Guía para agentes

Fuente única de verdad para todos los agentes (Claude y Gemini) en `JesusGonzalezA/savia`.

## Proyecto y arquitectura

**Savia** es una app iOS nativa en **SwiftUI + Swift 6** (concurrencia estricta, `@Observable`, iOS 26+) para gestionar plantas personales (casas, estancias, especies, riego inteligente con ET₀, salud y ambiente).

Arquitectura de **puertos y adaptadores** en paquetes SPM:
- `Domain`: Swift puro sin dependencias de Apple (`Foundation` mínimo). Modelos, reglas de riego/ambiente y protocolos de puerto (`Repository`, `WeatherProvider`, `PlantIdentifier`, `PlantDoctor`). Debe compilar y pasar `swift test` en Linux.
- `DesignSystem`: tokens y componentes SwiftUI derivados de `docs/diseno/tokens.json`.
- `Features`: pantallas y flujos SwiftUI que consumen `Domain` y `DesignSystem`.
- `Adapters`: implementaciones concretas (Open-Meteo, Pl@ntNet, Gemini, Llavero, CoreLocation, persistencia en memoria → SwiftData → CloudKit) y adaptadores falsos para tests.

Decisiones de arquitectura registradas en `docs/adr/`.

## Flujo obligatorio BDD/TDD

1. **Requisito** → redactar/actualizar `.feature` en español (`# language: es`) en `docs/requisitos/` con tags `@REQ-NNN`, `@area`, `@e2e`/`@dominio`, `@milestone-MX`.
2. **Revisión humana** → los cambios en `docs/requisitos/` requieren aprobación de `@JesusGonzalezA` (`CODEOWNERS`).
3. **Rojo** → escribir el test (dominio o E2E) que ejecuta el escenario y verificar que falla por el motivo esperado.
4. **Verde** → escribir el código mínimo para que pase.
5. **Refactor** → simplificar manteniendo todos los tests en verde.

### Regla de bugs

**NUNCA** arregles un bug sin antes añadir un escenario en `.feature` y un test E2E o de dominio que lo reproduzca en **rojo**. El fix es válido solo cuando ese test pasa a **verde** sin romper la suite.

## Código simple

- Aplica **YAGNI**: implementa solo lo que pide el requisito activo.
- Prefiere funciones pequeñas, tipos claros y librería estándar frente a abstracciones especulativas o dependencias externas.
- Un PR por issue, acotado y fácil de revisar.

## Seguridad y privacidad

- **Ubicación**: redondea las coordenadas a ~1 km (2 decimales) antes de enviarlas fuera del dispositivo (p. ej. Open-Meteo). Permiso CoreLocation *"mientras se usa"*.
- **Secretos y API keys**: guárdalas únicamente en el **Llavero** (iOS/macOS) o GitHub Secrets en CI. Nunca las escribas en código, commits, logs, fixtures ni tests (usa siempre adaptadores falsos en tests).
- **Fotos y EXIF**: elimina metadatos EXIF/GPS de cualquier foto antes de enviarla a servicios externos.
- **Proveedores de IA**: nunca envíes ubicación ni datos personales a Gemini ni a Pl@ntNet.

## Accesibilidad AA

Toda vista SwiftUI debe cumplir WCAG AA:
- **VoiceOver**: etiquetas, valores y hints claros en controles e iconos informativos; agrupa elementos compuestos cuando mejore la lectura.
- **Dynamic Type**: usa estilos tipográficos escalables de `DesignSystem` y layouts que no recorten texto en tamaños grandes.
- **Contraste**: mínimo 4.5:1 en texto normal y 3:1 en texto grande/componentes gráficos (claro y oscuro).
- **Áreas táctiles**: mínimo 44 × 44 pt en todo elemento interactivo.
- **Sin depender solo del color**: acompaña estados y alertas con texto o icono (SF Symbols).

## Sistema de diseño

- Usa exclusivamente tokens y componentes del paquete `DesignSystem`, sincronizados con `docs/diseno/tokens.json`.
- Nunca hardcodees colores (`Color(hex:)`), radios, espaciados ni fuentes directamente en `Features`. Si falta un token o componente, añádelo primero a `docs/diseno/tokens.json` y `DesignSystem`.

## Skills disponibles

Las skills compartidas viven en `.agents/skills/`. Carga la skill correspondiente antes de actuar:

- `nuevo-requisito`: crear o modificar requisitos BDD, `.feature`, índice/glosario e issue en GitHub.
- `bug-a-e2e`: diagnosticar y corregir un bug reproduciéndolo antes en `.feature` + test en rojo.
- `ciclo-tdd`: ejecutar el bucle rojo → verde → refactor priorizando tests de dominio y E2E.
- `revision`: auditar un PR en seguridad/privacidad, accesibilidad AA, rendimiento y `DesignSystem`.
- `diseno`: crear o modificar cualquier vista SwiftUI consultando `docs/diseno/tokens.json` y `DesignSystem`.
- `release`: preparar una versión con Conventional Commits, changelog, SemVer y verificación de suite.
