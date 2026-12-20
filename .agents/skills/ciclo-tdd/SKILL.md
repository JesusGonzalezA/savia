---
name: ciclo-tdd
description: Implementar requisitos o lógica en Savia con el bucle rojo-verde-refactor. Usar al escribir código nuevo o refactorizar, priorizando tests de dominio en Swift puro y E2E de usuario sobre unitarios frágiles.
---

Bucle estricto **rojo → verde → refactor** guiado por los escenarios `.feature` de `docs/requisitos/`.

## Estrategia de tests

- **Prioridad 1 — Tests de dominio (`Domain`)**: Swift puro, deterministas, compilables en Linux (`swift test`). Cubren reglas de riego, ET₀, calendario, validaciones y estados mediante protocolos y adaptadores falsos.
- **Prioridad 2 — Tests E2E (`@e2e`)**: recorren flujos reales de usuario en SwiftUI/XCUITest con adaptadores falsos para red/IA/clima.
- **Evita unitarios frágiles**: no testees detalles privados de implementación, getters triviales ni mocks acoplados a llamadas internas; testea comportamiento observable.

## Pasos

1. **Seleccionar un escenario**
   - Toma un único escenario aprobado de `docs/requisitos/` (o el siguiente comportamiento mínimo del requisito).
   - *Hecho cuando:* sabes exactamente qué aserción observable define el éxito.

2. **Rojo**
   - Escribe el test de dominio o E2E para ese escenario usando adaptadores falsos (nunca red real ni API keys).
   - Ejecuta el test y verifica que falla por ausencia de la funcionalidad.
   - *Hecho cuando:* el fallo en rojo es claro y atribuible al comportamiento pendiente.

3. **Verde**
   - Implementa el código mínimo para que el test pase. Aplica YAGNI: sin abstracciones especulativas ni código muerto.
   - *Hecho cuando:* el test nuevo y los existentes pasan en verde.

4. **Refactor**
   - Simplifica nombres, divide funciones largas y elimina duplicación manteniendo la suite en verde tras cada cambio.
   - Verifica concurrencia estricta de Swift 6 (sin warnings ni `@unchecked Sendable` injustificados).
   - *Hecho cuando:* el código es simple, legible y toda la suite sigue en verde.
