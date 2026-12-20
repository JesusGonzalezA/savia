# ADR 001: Arquitectura de puertos y adaptadores con `Domain` en Swift puro

- **Estado:** Aceptada
- **Fecha:** 2026-12-20

## Contexto

Savia es una app iOS nativa en SwiftUI + Swift 6 (`@Observable`, iOS 26+) con lógica de negocio rica (cálculo de riego con ET₀, alertas de ambiente, estados de plantas) y múltiples integraciones externas que cambiarán con el tiempo (persistencia en memoria → SwiftData → CloudKit; proveedores de clima e IA). Además, ejecutar tests de negocio en simuladores macOS es lento y caro en CI.

## Decisión

Estructurar el código en cuatro paquetes SPM desacoplados:

1. **`Domain`**: Swift puro sin dependencias de frameworks de Apple (`SwiftUI`, `UIKit`, `CoreLocation`, `SwiftData`). Contiene entidades, reglas de negocio y protocolos de puerto (`Repository`, `WeatherProvider`, `PlantIdentifier`, `PlantDoctor`). Debe compilar y pasar `swift test` en **Linux**.
2. **`DesignSystem`**: tokens derivados de `docs/diseno/tokens.json` y componentes SwiftUI reutilizables.
3. **`Features`**: pantallas y coordinación SwiftUI que consumen únicamente `Domain` y `DesignSystem`.
4. **`Adapters`**: implementaciones concretas de los puertos (Open-Meteo, Pl@ntNet, Gemini, Llavero, CoreLocation, persistencia) más adaptadores falsos deterministas para tests.

## Consecuencias

- **Positivas:**
  - Los tests de dominio corren en segundos en runners Linux de CI sin necesitar simulador ni red.
  - Sustituir persistencia (memoria → SwiftData → CloudKit) o proveedores de IA/clima no afecta a `Domain` ni a `Features`.
  - Los tests E2E pueden ejecutarse de forma determinista inyectando adaptadores falsos.
- **Negativas / Costes:**
  - Requiere disciplina para mantener `Domain` libre de imports de Apple y respetar los límites entre paquetes.
  - Pequeña capa de mapeo entre modelos de `Domain` y modelos de persistencia/API en `Adapters`.
