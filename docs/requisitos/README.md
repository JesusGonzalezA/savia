# Requisitos de Savia (BDD / Gherkin)

Aquí viven todos los requisitos funcionales de **Savia**, escritos en español llano para que cualquier persona sin conocimientos técnicos pueda leerlos, revisarlos y validarlos.

**Cada escenario que ves aquí es un test real.** Si un escenario cambia, cambia el test. Si aparece un bug, primero añadimos un escenario aquí que lo reproduzca y después arreglamos el código.

---

## Cómo leer un archivo `.feature`

Cada archivo describe una **Característica** y varios **Escenarios**:

- **Dado**: la situación inicial antes de hacer nada.
- **Cuando**: la acción que hace el usuario (o algo que ocurre, como un cambio en el tiempo).
- **Entonces**: el resultado visible que debe ocurrir.

### Etiquetas (tags)

| Etiqueta | Qué significa |
|---|---|
| `@REQ-NNN` | Identificador único del requisito. Enlaza el `.feature`, el issue de GitHub y los tests. |
| `@casa`, `@estancias`, `@plantas`, `@ajustes`, `@riego`, `@salud`, `@ambiente` | Área funcional. La CI usa estas etiquetas para ejecutar solo los tests de las áreas modificadas. |
| `@e2e` | Se verifica de principio a fin por la interfaz de la app (XCUITest). |
| `@dominio` | Se verifica en las reglas de negocio puras (Swift puro, corre rápido en Linux). |
| `@privacidad` | Afecta a datos sensibles (ubicación, fotos, claves) y requiere revisión extra. |
| `@milestone-M2` … `@milestone-M6` | Milestone al que pertenece el requisito. |

### Rangos de numeración

- `001–019`: Casa y ubicación
- `020–039`: Estancias
- `040–079`: Plantas, identificación y cuidados
- `080–089`: Ajustes y claves
- `100–119`: Riego inteligente (M4)
- `120–139`: Salud y plagas (M5)
- `140–159`: Consejos de ambiente (M6)

---

## Índice de requisitos (M2–M6)

| ID | Característica | Milestone | Tipo | Archivo |
|---|---|---|---|---|
| `@REQ-001` | Crear mi casa con su ubicación | M2 | E2E | [001-crear-casa.feature](casa/001-crear-casa.feature) |
| `@REQ-002` | Reglas de los datos de la casa | M2 | Dominio | [002-datos-de-la-casa.feature](casa/002-datos-de-la-casa.feature) |
| `@REQ-003` | La ubicación de mi casa se guarda de forma aproximada | M2 | Dominio · Privacidad | [003-privacidad-ubicacion.feature](casa/003-privacidad-ubicacion.feature) |
| `@REQ-004` | Editar mi casa | M2 | E2E | [004-editar-casa.feature](casa/004-editar-casa.feature) |
| `@REQ-005` | Borrar mi casa | M2 | E2E · Privacidad | [005-borrar-casa.feature](casa/005-borrar-casa.feature) |
| `@REQ-020` | Crear una estancia | M2 | E2E | [020-crear-estancia.feature](estancias/020-crear-estancia.feature) |
| `@REQ-021` | Reglas de los datos de una estancia | M2 | Dominio | [021-datos-de-la-estancia.feature](estancias/021-datos-de-la-estancia.feature) |
| `@REQ-022` | Editar una estancia | M2 | E2E | [022-editar-estancia.feature](estancias/022-editar-estancia.feature) |
| `@REQ-023` | Borrar una estancia | M2 | E2E | [023-borrar-estancia.feature](estancias/023-borrar-estancia.feature) |
| `@REQ-024` | Ver las estancias de mi casa | M2 | E2E | [024-ver-estancias.feature](estancias/024-ver-estancia.feature) |
| `@REQ-040` | Añadir una planta con una foto | M3 | E2E | [040-anadir-planta-con-foto.feature](plantas/040-anadir-planta-con-foto.feature) |
| `@REQ-041` | Identificar la especie de una planta por su foto | M3 | E2E | [041-identificar-por-foto.feature](plantas/041-identificar-por-foto.feature) |
| `@REQ-042` | Escribir la especie a mano | M3 | E2E | [042-especie-manual.feature](plantas/042-especie-manual.feature) |
| `@REQ-043` | Problemas al identificar una planta | M3 | E2E | [043-errores-identificacion.feature](plantas/043-errores-identificacion.feature) |
| `@REQ-044` | Apodo y estancia de una planta | M3 | Dominio | [044-apodo-y-estancia.feature](plantas/044-apodo-y-estancia.feature) |
| `@REQ-045` | Ficha de cuidados de la especie | M3 | E2E | [045-ficha-de-cuidados.feature](plantas/045-ficha-de-cuidados.feature) |
| `@REQ-046` | Editar una planta | M3 | E2E | [046-editar-planta.feature](plantas/046-editar-planta.feature) |
| `@REQ-047` | Mover una planta de estancia | M3 | E2E | [047-mover-planta.feature](plantas/047-mover-planta.feature) |
| `@REQ-048` | Borrar una planta | M3 | E2E · Privacidad | [048-borrar-planta.feature](plantas/048-borrar-planta.feature) |
| `@REQ-049` | Ver mis plantas por estancia | M3 | E2E | [049-plantas-por-estancia.feature](plantas/049-plantas-por-estancia.feature) |
| `@REQ-050` | Buscar una planta | M3 | E2E | [050-buscar-planta.feature](plantas/050-buscar-planta.feature) |
| `@REQ-051` | Aviso cuando falta una clave de IA | M3 | E2E | [051-clave-ia-no-configurada.feature](plantas/051-clave-ia-no-configurada.feature) |
| `@REQ-052` | Privacidad de las fotos de mis plantas | M3 | Dominio · Privacidad | [052-privacidad-fotos.feature](plantas/052-privacidad-fotos.feature) |
| `@REQ-053` | Escáner de plantas (Pokédex), compatibilidad y lista de deseos | M6 | E2E | [053-escaner-pokedex-y-deseos.feature](plantas/053-escaner-pokedex-y-deseos.feature) |
| `@REQ-080` | Gestionar mis claves de IA en Ajustes | M3 | E2E · Privacidad | [080-claves-ia.feature](ajustes/080-claves-ia.feature) |
| `@REQ-100` | Cálculo de cuánto y cuándo regar cada planta | M4 | Dominio | [100-calculo-riego.feature](riego/100-calculo-riego.feature) |
| `@REQ-101` | Posponer el riego por previsión de lluvia | M4 | Dominio | [101-posponer-por-lluvia.feature](riego/101-posponer-por-lluvia.feature) |
| `@REQ-102` | Pantalla Hoy con avisos de riego y marcar como hecho | M4 | E2E | [102-avisos-hoy-y-regar.feature](riego/102-avisos-hoy-y-regar.feature) |
| `@REQ-103` | Notificaciones locales diarias de riego | M4 | E2E | [103-notificaciones-riego.feature](riego/103-notificaciones-riego.feature) |
| `@REQ-104` | Consulta del tiempo con Open-Meteo y degradación sin conexión | M4 | Dominio · Privacidad | [104-clima-open-meteo.feature](riego/104-clima-open-meteo.feature) |
| `@REQ-120` | Flujo guiado de doctor de plantas en 4 pasos | M5 | E2E · Privacidad | [120-doctor-paso-a-paso.feature](salud/120-doctor-paso-a-paso.feature) |
| `@REQ-121` | Ajustar el plan de riego tras un diagnóstico | M5 | E2E | [121-ajustar-riego-tras-diagnostico.feature](salud/121-ajustar-riego-tras-diagnostico.feature) |
| `@REQ-122` | Seguimiento de un diagnóstico en la pantalla Hoy | M5 | E2E | [122-seguimiento-diagnostico.feature](salud/122-seguimiento-diagnostico.feature) |
| `@REQ-140` | Consejos de ventilación, heladas y olas de calor | M6 | Dominio | [140-consejos-ventilacion-y-clima.feature](ambiente/140-consejos-ventilacion-y-clima.feature) |
| `@REQ-141` | Consejos de reubicación por luz y ubicación interior o exterior | M6 | Dominio | [141-reubicacion-luz-y-exterior.feature](ambiente/141-reubicacion-luz-y-exterior.feature) |

Ver también el [glosario del dominio](glosario.md).
