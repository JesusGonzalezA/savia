# language: es
# Issue: #28
@REQ-141 @ambiente @dominio @milestone-M6
Característica: Consejos de reubicación por luz calculada y ubicación interior o exterior
  Como dueño de plantas
  Quiero que la app detecte cuando una planta recibe poca o demasiada luz calculada o está en exterior siendo de interior
  Para moverla a un lugar mejor según su orientación, despeje del cielo, exposición y época del año

  Escenario: Sugerir mover una planta de sol directo colocada en una estancia con poca luz calculada
    Dado que tengo "Romero" (necesita sol directo) en "Pasillo" (interior, patio interior o toldo, orientada al norte)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo explicando que "Romero" recibe poca luz
    Y sugiere moverlo a un espacio más luminoso

  Escenario: Sugerir mover una planta de sombra o luz indirecta expuesta a sol directo calculado
    Dado que tengo "Calathea" (no tolera sol directo) en "Salón sur" (interior, despejada, orientada al sur, pegada a la ventana en verano)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo avisando de que el sol directo puede quemar las hojas de "Calathea"
    Y sugiere moverla a un lugar con luz filtrada o media

  Escenario: Sugerir meter en interior una planta exclusivamente de interior colocada en exterior
    Dado que tengo "Monstera deliciosa" (planta de interior) en "Terraza" (exterior)
    Cuando se evalúan los consejos de reubicación
    Entonces se genera un consejo indicando que "Monstera deliciosa" es una planta de interior
    Y sugiere moverla a una estancia interior

  Escenario: Sugerir por nombre una estancia mejor si ya existe en mi casa
    Dado que tengo "Romero" (necesita sol directo) en "Pasillo" (interior, patio interior o toldo)
    Y que en mi casa también existe "Terraza" (exterior, despejada, orientada al sur)
    Cuando se evalúan los consejos de reubicación
    Entonces el consejo sugiere mover "Romero" a "Terraza"
    Y puedo moverla directamente desde un botón de acción rápida en el propio consejo

  Escenario: En invierno en latitudes medias no avisa de quemaduras por sol directo
    Dado que tengo una "Mala madre" (no tolera sol directo fuerte) en una estancia soleada en diciembre en Granada
    Cuando se evalúan los consejos de reubicación en invierno
    Entonces no se genera ningún aviso de quemaduras por sol directo

  Escenario: No mostrar consejo de reubicación cuando la luz calculada encaja con la especie
    Dado que tengo "Monstera deliciosa" (interior, luz media) en "Salón" (interior, calle o edificios enfrente, cerca de la ventana)
    Cuando se evalúan los consejos de reubicación
    Entonces no se genera ningún consejo de reubicación para "Monstera deliciosa"
