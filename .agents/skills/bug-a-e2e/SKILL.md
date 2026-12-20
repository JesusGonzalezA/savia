---
name: bug-a-e2e
description: Corregir un bug en Savia siguiendo reproducción estricta primero. Usar ante cualquier reporte de fallo, regresión o comportamiento incorrecto antes de tocar código de producción.
---

Regla innegociable: ningún bug se arregla sin antes tener un escenario y un test en **rojo** que lo reproduzcan.

## Pasos

1. **Reproducir y aislar**
   - Confirma el comportamiento actual frente al esperado y determina si el fallo vive en `Domain` (regla pura) o en el flujo de UI/adaptadores (`Features` / `Adapters`).
   - *Hecho cuando:* puedes describir la causa raíz y el nivel de test adecuado (`@dominio` o `@e2e`).

2. **Añadir escenario en `.feature`**
   - Localiza el `.feature` del área afectada en `docs/requisitos/` y añade un escenario en español que describa el comportamiento correcto que hoy falla, con los tags correspondientes (`@e2e` o `@dominio`).
   - *Hecho cuando:* el escenario refleja el caso exacto del bug sin filtrar detalles de implementación.

3. **Escribir el test en rojo**
   - Implementa el test E2E (XCUITest) o de dominio (`swift test` en `Domain`) que ejecuta el nuevo escenario.
   - Ejecútalo y confirma que **falla por el bug** (no por error de compilación o setup).
   - *Hecho cuando:* tienes evidencia de ejecución en **rojo** reproduciendo el fallo.

4. **Arreglar con el cambio mínimo**
   - Aplica la corrección más pequeña y directa que haga pasar el test, respetando YAGNI y `AGENTS.md`.
   - *Hecho cuando:* el nuevo test pasa a **verde**.

5. **Verificar regresión y refactorizar**
   - Ejecuta la suite afectada (`swift test` en `Domain` y tests E2E del área) y limpia duplicación si la hubiera manteniendo todo en **verde**.
   - *Hecho cuando:* toda la suite ejecutada pasa sin regresiones.
