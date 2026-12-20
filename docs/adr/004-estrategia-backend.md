# ADR 004: Estrategia de backend (local primero → .NET + PostgreSQL + S3 en M7+)

- **Estado:** Aceptada (actualizada 2026-12-20 con decisión de Camino B)
- **Fecha:** 2026-12-20

## Contexto

Savia funciona hoy como app iOS personal a coste cero (ver [ADR 002](002-ia-y-privacidad.md) y [ADR 003](003-licencias-y-escalado.md)). El desarrollador proviene de entorno web (**dotnet** y **Node**) y prefiere evitar depender en exclusiva de CloudKit para mantener la puerta abierta a web, Android e integraciones reales con **Home Assistant** y sensores.

## Decisión

### 1. Ahora (M2–M6, uso personal): **sin backend propio**
- **Datos personales** (casa, estancias, plantas, fotos, riegos): **SwiftData local** en el iPhone (`#21`).
- **Clima y ET₀:** llamada directa a **Open-Meteo** con coordenadas redondeadas a ~1 km.
- **IA (Pl@ntNet y Gemini):** llamada directa desde los adaptadores con las API keys del usuario guardadas en el **Llavero de iOS**.
- **Coste y mantenimiento:** 0 €, sin servidores que operar todavía.

### 2. Futuro (M7+): **Camino B — Backend completo propio (`.NET + PostgreSQL + S3`)**
Sustituye a CloudKit como nube objetivo. Vivirá en el mismo monorepo (`Backend/`) alineado con el contrato [docs/api/openapi.yaml](../api/openapi.yaml):

- **API / Runtime:** **.NET (Minimal API)** en contenedor.
- **Base de datos:** **PostgreSQL** (casa, estancias, plantas, historial de riegos/diagnósticos y caché compartida de `CareGuide` por especie).
- **Almacenamiento de fotos:** API compatible con **S3** (proveedor por definir más adelante).
- **Autenticación y seguridad:** *Sign in with Apple* + JWT, `rate limiting`, API keys de Pl@ntNet y Gemini únicamente en secretos del servidor.
- **Privacidad y RGPD:** seguir aplicando minimización (coordenadas redondeadas ~1 km, fotos sin EXIF/GPS antes de subirlas o enviarlas a IA, exportación y borrado completo de cuenta/datos).
- **Multiplataforma e integraciones:** habilita web/Android y webhooks/API real para **Home Assistant** y sensores remotos.
- **Impacto en iOS:** gracias a los puertos y adaptadores ([ADR 001](001-arquitectura-puertos-adaptadores.md)), `Domain` y `Features` no cambian; bastará implementar nuevos adaptadores HTTP en `Packages/Adapters`.

## Consecuencias

- **Positivas:**
  - Stack que el desarrollador domina al 100 % (.NET + PostgreSQL + S3).
  - Cero lock-in con el ecosistema Apple (sin dependencia de CloudKit).
  - Preparado para Home Assistant, sensores, web/Android y caché global de especies.
- **Negativas / Costes:**
  - Cuando se active en M7+ habrá que mantener auth, migraciones de BD, backups y obligaciones RGPD (borrado/exportación real de datos en servidor).
