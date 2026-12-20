# Backlog borrador: Milestones e Issues de Savia

> [!NOTE]
> Este es el borrador para revisar contigo **antes** de crear los milestones, issues y el GitHub Project en `JesusGonzalezA/savia`. Cuando me des el visto bueno, los vuelco todos automáticamente con `gh`.

---

## Milestones

| Milestone | Objetivo | Criterio de cierre |
|---|---|---|
| **M0 · Cimientos y harness** | Repo, estructura SPM/Xcode, `AGENTS.md`, skills, CI inteligente, versionado y trazabilidad BDD | CI en verde en PR de prueba, trazabilidad `.feature` ↔ tests activa |
| **M1 · Sistema de diseño** | Elegir dirección visual, definir tokens accesibles y crear paquete `DesignSystem` en SwiftUI | Tokens claro/oscuro AA + componentes base con previews |
| **M2 · Casa y estancias** | Registrar la casa (ubicación aproximada) y gestionar estancias | Todos los `@REQ-001..005` y `@REQ-020..024` en verde |
| **M3 · Plantas e identificación** | Alta con foto, Pl@ntNet, ficha de cuidados (Gemini), gestión de claves y listado/búsqueda | Todos los `@REQ-040..052` y `@REQ-080` en verde + SwiftData local |
| **M4 · Riego inteligente** | Motor de riego (especie × estancia × Open-Meteo/ET₀) + avisos locales + "ya regué" | Escenarios M4 en verde, notificaciones probadas en iPhone |
| **M5 · Salud y plagas** | Diagnóstico por foto con Gemini + pasos + ajuste automático del riego | Escenarios M5 en verde |
| **M6 · Consejos de ambiente** | Avisos de ventilación, heladas, olas de calor y mover dentro/fuera o sol/sombra | Escenarios M6 en verde |
| **M7 · Nube y preparación legal** | Backend `.NET + PostgreSQL + S3` (proveedor por definir), exportar/borrar datos, PrivacyInfo, política de privacidad y revisión licencias | Checklist de producción completo |
| **Futuro (épicas)** | Sensores de humedad, Home Assistant, modo vacaciones y riego automático | Solo épicas de referencia |

---

## Issues borrador por milestone

### M0 · Cimientos y harness
1. **Crear `AGENTS.md`, `CLAUDE.md`, `GEMINI.md` y `CODEOWNERS`** (`harness`)
   - Reglas de TDD/BDD, código simple, seguridad, accesibilidad y revisión obligatoria del humano en `docs/requisitos/`.
2. **Crear skills propias compartidas para Claude y Gemini** (`harness`)
   - `nuevo-requisito`, `bug-a-e2e`, `ciclo-tdd`, `revision`, `release`, `diseno`.
3. **Configurar estructura del proyecto iOS + paquetes SPM (`Domain`, `DesignSystem`, `Adapters`)** (`infra`) *(requiere Xcode)*
   - `Domain` en Swift puro compilable en Linux.
4. **Spike: ejecutar escenarios Gherkin en Swift (XCUITest + Swift Testing)** (`spike`, `bdd`)
   - Validar CucumberSwift o alternativa ligera para garantizar trazabilidad `@REQ-NNN` ↔ tests.
5. **Configurar CI en GitHub Actions con tests afectados, sharding y seguridad** (`ci`)
   - `Domain` en Linux en cada push; XCUITest solo de áreas tocadas (`@casa`, `@plantas`, etc.); `gitleaks`, Dependabot y CodeQL.
6. **Configurar versionado SemVer con Conventional Commits y `release-please`** (`ci`)
7. **Plantillas de issues, PRs, ADRs y tablero GitHub Project** (`gestion`)
   - Columnas: *Backlog → Listo → En curso → Revisión → Hecho*.
   - ADR-001 (arquitectura puertos y adaptadores), ADR-002 (proveedores de IA y privacidad), ADR-003 (licencias no comerciales).

### M1 · Sistema de diseño
8. **Cerrar dirección visual a partir del prototipo HTML** (`diseno`)
   - Elegir entre A (Botánica cálida), B (Liquid Glass) o C (Cuaderno) y ajustar detalles.
9. **Definir tokens de diseño (color claro/oscuro AA, tipografía Dynamic Type, espaciado, radios)** (`diseno`, `a11y`)
10. **Implementar paquete `DesignSystem` en SwiftUI** (`diseno`)
    - Tarjetas, chips, botones accesibles (≥44 pt), barra de confianza, estados vacíos y de error.

### M2 · Casa y estancias
11. **`@REQ-001` `@REQ-002` `@REQ-003`: Crear mi casa con ubicación aproximada** (`feature`, `casa`, `privacidad`)
12. **`@REQ-004` `@REQ-005`: Editar y borrar mi casa** (`feature`, `casa`, `privacidad`)
13. **`@REQ-020` `@REQ-021` `@REQ-024`: Crear y ver estancias con sus características** (`feature`, `estancias`)
14. **`@REQ-022` `@REQ-023`: Editar y borrar estancias (gestión de plantas dentro)** (`feature`, `estancias`)

### M3 · Plantas e identificación
15. **`@REQ-080` `@REQ-051`: Gestionar claves de Pl@ntNet y Gemini en Ajustes (Llavero iOS)** (`feature`, `ajustes`, `privacidad`)
16. **`@REQ-040` `@REQ-041` `@REQ-043` `@REQ-052`: Añadir planta con foto e identificación vía Pl@ntNet** (`feature`, `plantas`, `privacidad`)
17. **`@REQ-042` `@REQ-044`: Especie manual, apodo y asignación a estancia** (`feature`, `plantas`)
18. **`@REQ-045`: Ficha de cuidados de la especie vía Gemini (con caché por especie)** (`feature`, `plantas`)
19. **`@REQ-046` `@REQ-047` `@REQ-048`: Editar, mover de estancia y borrar plantas** (`feature`, `plantas`)
20. **`@REQ-049` `@REQ-050`: Listar plantas por estancia y buscar** (`feature`, `plantas`)
21. **Persistencia local con SwiftData** (`infra`) *(justo al cerrar M3, para poder usar la app en el día a día sin perder datos)*

### M4 · Riego inteligente *(requisitos `.feature` por redactar al cerrar M3)*
22. **Integrar Open-Meteo (previsión horaria, lluvia y evapotranspiración ET₀)** (`adapters`, `riego`)
23. **Motor de cálculo de riego en `Domain` (especie × estancia × clima × estación)** (`dominio`, `riego`)
24. **Pantalla "Hoy": avisos de cuánto y cuándo regar, posponer por lluvia y marcar "Hecho"** (`feature`, `riego`)
25. **Notificaciones locales diarias de riego** (`feature`, `riego`)

### M5 · Salud y plagas *(requisitos `.feature` por redactar)*
26. **Diagnóstico por foto con Gemini (enfermedades y plagas) y pasos de acción** (`feature`, `salud`)
27. **Ajustar automáticamente el plan de riego tras un diagnóstico** (`feature`, `salud`, `riego`)

### M6 · Consejos de ambiente *(requisitos `.feature` por redactar)*
28. **Recomendaciones de ventilación, heladas, olas de calor y reubicación (interior/exterior, sol/sombra)** (`feature`, `ambiente`)

### M7 · Nube y preparación legal
29. **Sincronización con backend `.NET + PostgreSQL + S3` (proveedor por definir) + exportar y borrar todos mis datos** (`infra`, `privacidad`)
30. **Manifiesto de privacidad (`PrivacyInfo.xcprivacy`), política de privacidad RGPD y revisión de licencias comerciales** (`legal`, `privacidad`)

### Futuro (épicas)
31. **Épica: Sensores de humedad Bluetooth/Wi-Fi** (`futuro`)
32. **Épica: Integración con Home Assistant** (`futuro`)
33. **Épica: Modo vacaciones y riego automatizado** (`futuro`)

---

## Etiquetas propuestas en GitHub
`feature`, `bug`, `spike`, `harness`, `ci`, `infra`, `diseno`, `bdd`, `a11y`, `privacidad`, `legal`, `gestion`, `casa`, `estancias`, `plantas`, `ajustes`, `riego`, `salud`, `ambiente`, `futuro`.
