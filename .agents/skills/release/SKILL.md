---
name: release
description: Preparar una release de Savia: validar Conventional Commits, changelog, bump SemVer, suite completa de tests y notas de versión. Usar al cortar una versión o publicar una build.
---

Flujo para preparar y verificar una nueva versión de Savia.

## Pasos

1. **Verificar estado del repositorio y commits**
   - Comprueba que la rama está actualizada con `main` y sin cambios sin commitear.
   - Revisa los commits desde el último tag y valida formato **Conventional Commits** (`feat:`, `fix:`, `docs:`, `refactor:`, `test:`, `chore:`, `BREAKING CHANGE:`).
   - *Hecho cuando:* el rango de commits es limpio y determina sin ambigüedad el bump SemVer (`patch`, `minor` o `major`).

2. **Ejecutar la suite completa**
   - Ejecuta `swift test` en el paquete `Domain` (y el resto de paquetes SPM).
   - En macOS con Xcode disponible, ejecuta la suite E2E completa (`XCUITest`) y verifica compilación de release sin warnings de concurrencia ni secretos expuestos.
   - *Hecho cuando:* todas las pruebas y checks de seguridad están en verde (si falta Xcode en la máquina actual, documéntalo explícitamente como pendiente en CI).

3. **Actualizar versión y changelog**
   - Calcula la siguiente versión SemVer (`vX.Y.Z`) y actualiza `CHANGELOG.md` (o verifica el PR generado por `release-please` si está activo en CI).
   - Redacta notas de versión breves en español agrupadas por: **Novedades**, **Correcciones** y **Cambios internos**, enlazando issues y requisitos `@REQ-NNN`.
   - *Hecho cuando:* versión, changelog y notas reflejan exactamente los cambios incluidos.

4. **Checklist de distribución**
   - Comprueba `PrivacyInfo.xcprivacy` y textos de permisos si se añadieron nuevas capacidades (ubicación, cámara, notificaciones).
   - Si aplica TestFlight, confirma que el número de build proviene de la ejecución de CI y no hay API keys empaquetadas en el binario.
   - *Hecho cuando:* la release está lista para etiquetar/publicar tras confirmación humana.
