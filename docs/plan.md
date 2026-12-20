# Plan: Savia 🌱, app de gestión de plantas (iOS nativa)

## ✅ Decisiones tomadas (20/12/2026)
| Tema | Decisión |
|---|---|
| Nombre | **Savia**, repo **público** `JesusGonzalezA/savia` (los minutos de CI en macOS pasan a ser gratis en runners estándar, así que podemos ser menos tacaños; hay que vigilar los secretos y elegir licencia) |
| Distribución | Gratis por ahora (instalar desde Xcode y reinstalar cada 7 días). TestFlight queda pendiente de decidir |
| IA | Ya tienes API keys de **Pl@ntNet** y **Gemini**. Se guardan en el Llavero, **nunca en el repo** |
| Diseño | **Prototipo HTML navegable** |
| Persistencia | Memoria → SwiftData local después de M3 → Backend `.NET + PostgreSQL + S3` en M7 (proveedor por definir, ver ADR-004) |
| API keys | Mac: Llavero de macOS. iPhone: pantalla de Ajustes de la app → Llavero de iOS. CI: GitHub Secrets (no se exponen a PRs de forks) |
| Entorno | Hace falta actualizar a macOS Tahoe 26.6 o superior, liberar unos 40 GB e instalar Xcode 27.x |

> [!IMPORTANT]
> **Bloqueante:** en este Mac solo están las *Command Line Tools*, no **Xcode** completo. Para compilar, probar e instalar una app iOS hace falta instalar Xcode desde la App Store y ejecutar `sudo xcode-select -s /Applications/Xcode.app`.

Estado del entorno: la carpeta `garden` está vacía y sin git. `gh` tiene sesión iniciada como **JesusGonzalezA**.

---

## 1. Nombre (por decidir)

Lista corta: corto, fácil de decir en español, sirve como nombre de app y de repo.

| Nombre | Por qué | Repo |
|---|---|---|
| **Savia** | Lo que alimenta a la planta. Corto y cálido | `savia` |
| **Brote** | Crecimiento, empezar algo | `brote` |
| **Mimo** | "Mimar tus plantas", cercano | `mimo-plantas` |
| **Raíz** | Base, casa, pertenencia | `raiz` |
| **Verdor** | Descriptivo, elegante | `verdor` |
| **Gota** | Muy centrado en el riego (puede quedarse corto) | `gota` |

Mi recomendación es **Savia**. Antes de cerrarlo, comprobar que no choca con nada en la App Store ni en GitHub.

---

## 2. Decisiones técnicas propuestas

| Área | Propuesta | Por qué |
|---|---|---|
| UI | **SwiftUI** + Swift 6 (concurrencia estricta), `@Observable`, iOS 26+ | Nativo, moderno y con poco código |
| Arquitectura | **Puertos y adaptadores** sencillos: un paquete `Domain` en Swift puro (reglas de riego, modelos) + `Features` (pantallas) + `Adapters` (clima, IA, persistencia) | La lógica de negocio se prueba sin simulador y **en Linux** (CI barata) |
| Datos | En memoria detrás de un protocolo `Repository`, después **SwiftData** local, y en M7+ backend propio **`.NET + PostgreSQL + S3`** (proveedor por definir, ver ADR-004) | Permite abrir a web/Android e integrar Home Assistant sin lock-in de Apple |
| Clima | **Open-Meteo**: gratis, sin API key, previsión horaria y **evapotranspiración (ET₀)** | La ET₀ es justo el dato científico para calcular cuánta agua pierde una planta |
| Notificaciones | Notificaciones locales (`UserNotifications`) | Sin servidor |
| Ubicación | CoreLocation con permiso *"mientras se usa"*. **Coordenadas redondeadas a unos 1 km** antes de mandarlas fuera | Privacidad por diseño |

### 2.1 IA (identificación y diagnóstico): **hay que investigarlo en un spike**

| Opción | Coste | Para qué | Pegas |
|---|---|---|---|
| **Pl@ntNet API** | Gratis, 500 identificaciones al día | Identificar especies (es muy bueno en esto) | Solo para uso no comercial. No diagnostica |
| **Gemini API, nivel gratuito** (AI Studio) | Gratis, con límites | Identificar, diagnosticar plagas y enfermedades, dar consejos | En el nivel gratuito Google **puede usar los datos para entrenar** (fotos de plantas, vale; ubicación, nunca) |
| **Apple Foundation Models** (en el dispositivo) | Gratis y privado | Redactar consejos y estructurar datos; parece que acepta imágenes | Hay que confirmar su calidad con plantas |
| Vercel AI Gateway / DeepSeek | Unos 5 € de crédito | Alternativa de pago barata | DeepSeek no tiene visión fiable |

> [!NOTE]
> Tu suscripción **Google AI Pro no incluye API**: sirve para la app de Gemini, no para llamarla desde código. El nivel gratuito de la API de AI Studio es independiente y basta con una cuenta de Google.

**Propuesta:** un protocolo `PlantIdentifier` / `PlantDoctor` con adaptadores intercambiables. Empezar con **Pl@ntNet para identificar + Gemini (gratis) para diagnosticar**, y un *adaptador falso* para los tests. La API key no va dentro de la app: en la v1 la pones tú desde Ajustes y se guarda en el Llavero. Más adelante pasaría por un proxy.

### 2.2 Distribución y versionado ("siempre la última versión, sin App Store")

| Opción | Coste | Experiencia |
|---|---|---|
| **Apple ID gratis** + instalar desde Xcode | 0 € | La app **caduca a los 7 días** y hay que reinstalarla desde el Mac |
| **Apple Developer Program** + **TestFlight** desde la CI | 99 €/año | Cada merge a `main` publica una build y el iPhone **se actualiza solo**. Incluye WeatherKit, CloudKit y notificaciones push |

Versionado: **Conventional Commits** + `release-please` para el SemVer y el changelog. El número de build sale del número de ejecución de la CI.

---

## 3. Calidad y harness (cómo trabajamos los agentes)

### 3.1 Requisitos → Gherkin → tests (TDD/BDD)
- Cada requisito es un archivo `.feature` **en español** dentro de `docs/requisitos/`, con un ID (`@REQ-012`) y el enlace a su issue.
- **Cada escenario se ejecuta**: los de interfaz como E2E con XCUITest (vía **CucumberSwift**, a validar en un spike) y los de reglas como tests del dominio.
- Un chequeo en la CI garantiza la **trazabilidad**: ningún escenario sin test y ningún requisito sin issue.
- `CODEOWNERS` te asigna como revisor obligatorio **solo** de `docs/requisitos/`. Ahí es donde pones el foco.

Ejemplo del estilo (lo que revisarías tú):

```gherkin
# language: es
@REQ-020 @riego
Característica: Aviso de riego según el tiempo
  Como dueño de plantas
  Quiero que me avise cuándo regar
  Para no regarlas de más ni de menos

  Escenario: Una planta de exterior no necesita riego si va a llover
    Dado que tengo un "Romero" en la estancia "Terraza", que es exterior y mira al sur
    Y que tocaba regarlo hoy
    Cuando la previsión dice que mañana lloverán 8 litros por metro cuadrado
    Entonces no recibo aviso de riego hoy
    Y veo el motivo "Se espera lluvia mañana"
```

### 3.2 Flujo obligatorio para los agentes (Claude y Gemini)
1. **Requisito nuevo** → issue + `.feature` → revisión humana → test en rojo → código → verde → refactor.
2. **Bug** → primero un escenario E2E que lo reproduzca (rojo) y después el arreglo.
3. Un PR por issue, pequeño y con checklist de seguridad, accesibilidad y rendimiento.

### 3.3 Estructura del harness
- `AGENTS.md` como fuente única. `CLAUDE.md` y `GEMINI.md` apuntan a él.
- Skills propias en una sola carpeta, enlazadas para ambas herramientas:
  - `nuevo-requisito`: entrevista breve, `.feature`, issue y milestone.
  - `bug-a-e2e`: reproducir el bug con un escenario antes de tocar código.
  - `ciclo-tdd`: rojo → verde → refactor, con reglas de código simple.
  - `revision`: seguridad (ubicación, keys, OWASP MASVS), accesibilidad (VoiceOver, Dynamic Type, contraste), rendimiento.
  - `release`: versión, changelog y TestFlight.
  - `diseno`: aplicar los tokens del sistema de diseño y no inventar estilos.

### 3.4 CI inteligente (GitHub Actions)
> [!WARNING]
> En repos privados, los minutos de **macOS cuentan 10 veces**: el plan gratuito da unos 200 minutos reales de macOS al mes. La CI tiene que ser tacaña.

- **Dominio en Linux** (`swift test` en ubuntu): rápido y barato, en cada push.
- **Solo lo afectado:** filtro por rutas que cambian. Cada `.feature` está etiquetado por área, así que solo se lanzan los E2E de las áreas tocadas.
- **Sharding** de XCUITest en paralelo entre varios simuladores (`-parallel-testing-enabled`), además de caché de SPM y de DerivedData.
- La suite E2E completa corre solo al hacer merge a `main` y cada noche.
- Seguridad: Dependabot, escaneo de secretos (gitleaks) y CodeQL para Swift.

### 3.5 Preparado para producción (sin publicar todavía)
- Manifiesto de privacidad de Apple (`PrivacyInfo.xcprivacy`), textos claros en los permisos y **política de privacidad** (RGPD: minimizar datos, tratarlos en el dispositivo, poder borrarlos).
- Licencias: Pl@ntNet y Open-Meteo gratis son **no comerciales**. Si un día se comercializa, hay que cambiar de plan (documentado en un ADR).
- Accesibilidad AA desde el diseño. Telemetría: ninguna por ahora.

---

## 4. Sistema de diseño y bocetos (lo primero)
1. **Moodboard y dirección visual:** 2 o 3 propuestas (p. ej. "botánica cálida", "minimal con Liquid Glass", "cuaderno de jardín").
2. **Tokens:** color (con modo oscuro y contraste AA), tipografía con Dynamic Type, espaciado, radios, iconos (SF Symbols).
3. **Bocetos de baja fidelidad** de los flujos clave: alta de casa → estancias → añadir planta con foto → ficha de planta → avisos de hoy → diagnóstico.
4. **Alta fidelidad** de 4 o 5 pantallas y después los componentes en SwiftUI (`DesignSystem` como paquete propio).

Herramienta: puedo trabajar en **Figma** (tengo conexión), en **HTML navegable** o con **imágenes generadas**.

---

## 5. Milestones (borrador)

```mermaid
flowchart LR
  M0["M0 Cimientos y harness"] --> M1["M1 Diseño"]
  M1 --> M2["M2 Casa y estancias"]
  M2 --> M3["M3 Plantas + identificación"]
  M3 --> M4["M4 Riego inteligente"]
  M4 --> M5["M5 Salud y plagas"]
  M4 --> M6["M6 Consejos de ambiente"]
  M5 --> M7["M7 Persistencia y nube"]
  M6 --> M7
  M7 --> F["Futuro: sensores, Home Assistant, vacaciones, riego automático"]
```

| Milestone | Contenido principal | Issues de ejemplo |
|---|---|---|
| **M0 Cimientos** | Repo privado, proyecto Xcode y paquetes SPM, AGENTS.md y skills, CI, plantillas de issue, GitHub Project, versionado, ADRs | "Configurar CI con tests afectados", "Skill nuevo-requisito", "Spike: Gherkin ejecutable en Swift", "Spike: proveedores de IA" |
| **M1 Diseño** | Moodboard, tokens, bocetos, componentes base | "Elegir dirección visual", "Tokens de color accesibles" |
| **M2 Casa** | Registrar la casa (ubicación), estancias (luz, interior/exterior, orientación, aire/calefacción) | REQ "Crear mi casa", REQ "Añadir estancia" |
| **M3 Plantas** | Alta con foto, identificación, ficha de cuidados, asignar a estancia | REQ "Identificar planta por foto" |
| **M4 Riego** | Motor de riego (especie × estancia × clima/ET₀ × estación) + avisos de cuánto y cuándo + "ya regué" | REQ "Aviso de riego", REQ "Posponer por lluvia" |
| **M5 Salud** | Foto, diagnóstico (enfermedad o plaga), tratamiento y ajuste del riego | REQ "Diagnosticar hojas amarillas" |
| **M6 Ambiente** | Ventilar, mover dentro/fuera, sol/sombra según la previsión (heladas, olas de calor) | REQ "Aviso de helada para plantas de exterior" |
| **M7 Persistencia y backend** | Backend propio (`.NET + PostgreSQL + S3`, proveedor por definir), exportar y borrar datos | — |
| **Futuro** | Sensores de humedad, Home Assistant, modo vacaciones, riego automático | Solo como épicas |

> [!TIP]
> "Todo en memoria" significa que **los datos se pierden al cerrar la app**. Para usarla de verdad en el día a día, propongo adelantar SwiftData (local, sin nube) justo después de M3. El paso a la nube sigue quedando para M7.

---

## 6. Próximos pasos
1. Cerrar el **nombre** y las **decisiones abiertas** (abajo).
2. Crear el repo privado, el esqueleto, el harness y la CI (M0).
3. Iterar en el **diseño** (M1) mientras escribimos los `.feature` de M2 y M3 para que los revises.
4. Volcar los issues y milestones a GitHub con un Project tablero (Backlog → Listo → En curso → Revisión → Hecho).
