# ADR 003: Licencias de servicios externos y ruta de escalado

- **Estado:** Aceptada
- **Fecha:** 2026-12-20

## Contexto

En la fase inicial Savia es un proyecto personal gratuito con repositorio público (`JesusGonzalezA/savia`), instalado directamente desde Xcode (Apple ID gratuito, caducidad de 7 días). Los servicios elegidos en sus planes gratuitos tienen restricciones de uso comercial y límites de cuota.

## Decisión

1. **Fase actual (uso personal, coste 0 €):**
   - **Open-Meteo** (plan gratuito): uso no comercial.
   - **Pl@ntNet API** (plan gratuito, 500 identificaciones/día): uso no comercial.
   - **Gemini API** (nivel gratuito AI Studio): sujeto a límites de cuota y política de entrenamiento de Google (mitigado por ADR 002).
   - **Persistencia:** memoria en M2–M3 → **SwiftData** local tras M3 → **CloudKit** privado en M7 (requiere Apple Developer Program).
   - **Distribución:** instalación local desde Xcode hasta decidir si activar TestFlight.
2. **Ruta de escalado si Savia se publica o comercializa:**
   - **Apple Developer Program** (99 €/año): habilita TestFlight automático desde CI, CloudKit, WeatherKit y distribución en App Store.
   - **Clima comercial:** migrar el adaptador `WeatherProvider` a **WeatherKit** (incluido en Apple Developer) o plan comercial de Open-Meteo.
   - **IA comercial y claves:** sustituir la introducción manual de API keys por un **proxy backend** con rate limiting y migrar a planes comerciales (Gemini API de pago sin entrenamiento sobre datos de usuario, plan comercial de Pl@ntNet o modelos en dispositivo).

## Consecuencias

- **Positivas:**
  - Arranque a coste cero con servicios de alta calidad científica (ET₀ e identificación botánica).
  - La arquitectura de puertos y adaptadores (ADR 001) permite cambiar de proveedor comercial sin reescribir el dominio ni la UI.
- **Negativas / Costes:**
  - Prohibido monetizar o publicar comercialmente la app sin ejecutar antes el cambio de planes/adaptadores documentado aquí.
  - Mientras no haya Apple Developer Program, la app instalada en iPhone caduca cada 7 días y CloudKit queda diferido a M7.
