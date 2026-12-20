# ADR 004: Estrategia de backend (local primero → BFF stateless opcional)

- **Estado:** Aceptada
- **Fecha:** 2026-12-20

## Contexto

Savia empezó como app iOS personal a coste cero (ver [ADR 002](002-ia-y-privacidad.md) y [ADR 003](003-licencias-y-escalado.md)). Al avanzar hacia M4 (riego inteligente), M5 (doctor paso a paso) e integraciones futuras (sensores, Home Assistant, posible apertura a más usuarios), surge la pregunta de si necesitamos un backend propio y cómo diseñarlo para no sobreingenierizar hoy ni encerrarnos mañana.

## Decisión

### 1. Ahora (M2–M6, uso personal): **sin backend propio**
- **Datos personales** (casa, estancias, plantas, fotos, riegos): **SwiftData local** en el iPhone (`#21`).
- **Clima y ET₀:** llamada directa a **Open-Meteo** con coordenadas redondeadas a ~1 km.
- **IA (Pl@ntNet y Gemini):** llamada directa desde los adaptadores con las API keys del usuario guardadas en el **Llavero de iOS**.
- **Coste y mantenimiento:** 0 €, sin servidores que operar, privacidad máxima.

### 2. Cuándo sí hará falta un backend (M7+ / apertura pública)
Un backend propio solo se justifica cuando ocurra **al menos uno** de estos hitos:
1. **Abrir Savia a más usuarios:** evitar que cada persona tenga que crear sus propias API keys de Pl@ntNet/Gemini y proteger nuestras claves con **App Attest** + *rate limiting*.
2. **Compartir caché de fichas de cuidados:** guardar la ficha generada por Gemini por especie (`scientificName`) para no pagar dos veces por la misma consulta.
3. **Integraciones externas con push:** recibir webhooks de **Home Assistant** o sensores remotos y enviar notificaciones **APNs**.

### 3. Diseño objetivo del futuro backend: **BFF / Proxy stateless sin PII**
Cuando llegue el momento, el backend será un servicio ligero (p. ej. **Cloudflare Workers** o contenedor serverless) que:
- **Nunca guarda PII del usuario** (ni ubicación, ni dirección, ni casa, ni estancias, ni fotos): actúa como proxy validado con `App Attest` (y opcionalmente *Sign in with Apple*).
- **Mantiene únicamente caché compartida por especie** (KV / Postgres) para `CareGuide`.
- **No modifica `Domain` ni `Features`:** gracias a [ADR 001](001-arquitectura-puertos-adaptadores.md), bastará añadir adaptadores HTTP en `Packages/Adapters` que implementen los mismos protocolos (`PlantIdentifier`, `CareGuideProvider`, `PlantDoctor`) siguiendo el contrato borrador de [docs/api/openapi.yaml](../api/openapi.yaml).
- **Sincronización personal del usuario:** delegada a **CloudKit privado** (cifrado en el iCloud de cada usuario), evitando construir cuentas propias o bases de datos multi-tenant con fotos/ubicaciones.

## Consecuencias

- **Positivas:**
  - Velocidad máxima de desarrollo hoy sin costes de infraestructura ni carga de RGPD por almacenar datos domésticos en servidores propios.
  - Contrato OpenAPI listo para implementar el proxy en cualquier momento sin reescribir la app.
- **Negativas / Costes:**
  - En la v1 personal, cada usuario introduce sus propias claves en Ajustes y la caché de fichas es local por dispositivo.
  - Cuando se active el backend habrá que configurar `App Attest`, observabilidad, cuotas por usuario y planes comerciales de Pl@ntNet/Gemini (ADR 003).
