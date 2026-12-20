# ADR 002: Proveedores de IA y privacidad por diseño

- **Estado:** Aceptada
- **Fecha:** 2026-12-20

## Contexto

Savia necesita identificar especies a partir de fotos, diagnosticar plagas/enfermedades y consultar previsión meteorológica con evapotranspiración (ET₀). El repositorio `JesusGonzalezA/savia` es **público**, la ubicación del domicilio es un dato sensible y el nivel gratuito de la API de Gemini (AI Studio) puede usar los datos enviados para entrenamiento.

## Decisión

1. **Separación de responsabilidades detrás de puertos:**
   - `PlantIdentifier` → **Pl@ntNet API** (identificación botánica especializada).
   - `PlantDoctor` → **Gemini API** nivel gratuito de AI Studio (diagnóstico de salud/plagas y consejos).
   - `WeatherProvider` → **Open-Meteo** (previsión horaria y ET₀ sin API key).
   - En un spike futuro se evaluará **Apple Foundation Models** en el dispositivo como alternativa privada.
2. **Privacidad estricta en el envío de datos:**
   - **Ubicación:** permiso CoreLocation *"mientras se usa"*; las coordenadas se redondean a **~1 km (2 decimales)** antes de enviarse a Open-Meteo.
   - **Aislamiento de IA:** nunca se envía ubicación ni datos personales a Gemini ni a Pl@ntNet.
   - **Limpieza de imágenes:** se eliminan todos los metadatos **EXIF/GPS** de las fotos antes de enviarlas a cualquier API externa.
3. **Gestión de credenciales:**
   - Las API keys nunca entran en el repositorio, binario, logs ni tests.
   - En iOS se introducen en Ajustes y se almacenan en el **Llavero de iOS**; en desarrollo local en el **Llavero de macOS**; en CI en **GitHub Secrets** (no expuestos a forks).

## Consecuencias

- **Positivas:**
  - Riesgo mínimo de fuga de ubicación doméstica o credenciales en un repositorio público.
  - Cumplimiento natural de minimización de datos (RGPD) y manifiesto de privacidad de Apple (`PrivacyInfo.xcprivacy`).
  - Fácil migración futura a modelos on-device o a un proxy propio cambiando solo el adaptador.
- **Negativas / Costes:**
  - En la v1 el usuario debe configurar sus propias API keys en Ajustes para usar funciones de IA.
  - Redondear coordenadas a ~1 km reduce mínimamente la precisión microclimática, aceptable para el cálculo de riego.
