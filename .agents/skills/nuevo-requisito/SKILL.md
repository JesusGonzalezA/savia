---
name: nuevo-requisito
description: Crear o modificar requisitos BDD de Savia. Usar cuando se propone una funcionalidad, cambia comportamiento esperado o se necesita un archivo .feature en docs/requisitos/ con su issue en GitHub.
---

Flujo para convertir una necesidad en un requisito BDD revisable y trazable.

## Pasos

1. **Entrevista breve (máx. 3-5 preguntas)**
   - Aclara actor, objetivo, casos límite relevantes (errores, permisos, privacidad, estado vacío) y milestone objetivo (`M0`–`M7`).
   - Consulta `docs/requisitos/glosario.md` para reutilizar el vocabulario exacto del dominio y `docs/requisitos/README.md` para asignar el siguiente ID `@REQ-NNN` libre.
   - *Hecho cuando:* no quedan ambigüedades de comportamiento ni de vocabulario.

2. **Redactar el `.feature` en español**
   - Crea o actualiza `docs/requisitos/<area>/<slug>.feature` empezando con `# language: es`.
   - Etiqueta la característica con `@REQ-NNN`, `@<area>`, `@e2e` o `@dominio` (o ambos según escenarios) y `@milestone-MX`.
   - Escribe escenarios observables desde la perspectiva del usuario o del dominio (sin detalles de implementación ni IDs internos).
   - Incluye referencia al issue cuando exista (`# Issue: #N`).
   - *Hecho cuando:* cada escenario tiene `Dado / Cuando / Entonces` verificable y usa términos del glosario.

3. **Actualizar índice y glosario**
   - Añade o actualiza la entrada en `docs/requisitos/README.md`.
   - Si introdujiste un concepto de dominio nuevo, defínelo en `docs/requisitos/glosario.md`.
   - *Hecho cuando:* el requisito aparece en el índice y ningún término nuevo queda sin definir.

4. **Crear el issue en GitHub**
   - Crea el issue con `gh issue create` (o deja el borrador listo si no hay red/permiso) usando la estructura de `.github/ISSUE_TEMPLATE/requisito.yml`, asignando etiqueta `requisito` y el milestone correspondiente.
   - Enlaza el número de issue en el `.feature` y en `docs/requisitos/README.md`.
   - *Hecho cuando:* existe trazabilidad bidireccional entre issue, `.feature` e índice, listo para revisión humana (`CODEOWNERS`).
