---
name: diseno
description: Consultar tokens y componentes antes de crear o modificar cualquier vista SwiftUI en Savia. Usar siempre que se toque UI en Features o DesignSystem para mantener coherencia visual y accesibilidad AA.
---

Toda vista SwiftUI de Savia se construye exclusivamente con `DesignSystem` y los tokens de `docs/diseno/tokens.json`.

## Pasos

1. **Consultar fuente de diseño antes de escribir UI**
   - Lee `docs/diseno/tokens.json` (colores semánticos claro/oscuro, tipografía, espaciado, radios, elevación).
   - Revisa los componentes ya existentes en el paquete `DesignSystem` y, si aplica, el prototipo en `docs/diseno/`.
   - *Hecho cuando:* identificas qué tokens y componentes existentes cubren la vista.

2. **Evolucionar tokens o componentes primero (si falta algo)**
   - Si necesitas un nuevo token o componente reutilizable, añádelo primero a `docs/diseno/tokens.json` y al paquete `DesignSystem` con soporte claro/oscuro y contraste AA verificado.
   - Nunca inventes colores (`Color(hex:)`, `Color(red:)`), radios, paddings mágicos ni fuentes fuera de `DesignSystem`.
   - *Hecho cuando:* `DesignSystem` expone las piezas necesarias sin estilos ad hoc en `Features`.

3. **Construir la vista en `Features`**
   - Compón la pantalla usando únicamente componentes y tokens de `DesignSystem` e iconos de SF Symbols.
   - Garantiza accesibilidad AA: VoiceOver, Dynamic Type (sin truncar texto en tamaños grandes), áreas táctiles ≥ 44 × 44 pt y estados comunicados con texto o icono además del color.
   - Añade `#Preview` cubriendo modo claro, modo oscuro y Dynamic Type grande (`accessibilityExtraLarge`).
   - *Hecho cuando:* la vista compila sin hardcodes visuales y cumple los criterios AA.
