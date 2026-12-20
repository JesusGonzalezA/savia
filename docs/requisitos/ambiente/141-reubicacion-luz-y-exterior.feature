# language: es
# Issue: #28
@REQ-141 @ambiente @dominio @milestone-M6
Característica: Consejos de reubicación por luz y ubicación interior o exterior
  Como dueño de plantas
  Quiero que la app detecte cuando una planta está en una estancia inadecuada para su especie
  Para moverla a un lugar con mejor luz o ubicación antes de que se deteriore

  Escenario: Sugerir mover una planta de sol directo colocada en una estancia con poca luz
    Dado que tengo "Romero" (necesita sol directo) en "Pasillo" (interior, poca luz)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo explicando que "Romero" recibe poca luz
    Y sugiere moverlo a un espacio más luminoso

  Escenario: Sugerir mover una planta de sombra o luz indirecta expuesta a sol directo
    Dado que tengo "Calathea" (no tolera sol directo) en "Salón sur" (sol directo)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo avisando de que el sol directo puede quemar las hojas de "Calathea"
    Y sugiere moverla a un lugar con luz filtrada o media

  Escenario: Sugerir meter en interior una planta exclusivamente de interior colocada en exterior
    Dado que tengo "Monstera deliciosa" (planta de interior) en "Terraza" (exterior)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo indicando que "Monstera deliciosa" es una planta de interior
    Y sugiere moverla a una estancia interior

  Escenario: Sugerir por nombre una estancia mejor si ya existe en mi casa
    Dado que tengo "Romero" (necesita sol directo) en "Pasillo" (poca luz)
    Y que en mi casa también existe "Terraza" (exterior, sol directo)
    Cuando se evalúan los consejos de reubicación
    Entonces el consejo sugiere mover "Romero" a "Terraza"

  Escenario: No mostrar consejo de reubicación cuando la estancia encaja con la especie
    Dado que tengo "Monstera deliciosa" (interior, luz media) en "Salón" (interior, luz media)
    Cuando se evalúan los consejos de reubicación
    Entonces no se genera ningún consejo de reubicación para "Monstera deliciosa"
