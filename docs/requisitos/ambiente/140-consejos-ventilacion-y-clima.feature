# language: es
# Issue: #28
@REQ-140 @ambiente @dominio @milestone-M6
Característica: Consejos de ventilación, climatización activa, heladas y olas de calor
  Como dueño de plantas
  Quiero recibir consejos de ambiente según mi estancia, la posición de cada planta y la previsión meteorológica
  Para proteger mis plantas del aire viciado, corrientes directas de calefacción o aire, heladas y calor extremo

  Escenario: Recomendar ventilar solo cuando la calefacción o el aire están activos
    Dado que tengo plantas en "Salón" (interior, con ventana que se puede abrir y con calefacción)
    Cuando la máxima exterior baja de 16 °C y se evalúan los consejos de ambiente del día
    Entonces se genera un consejo recomendando ventilar "Salón" unos minutos al día
    Y cuando el tiempo exterior es templado (20 °C) no se genera ese consejo de ventilación

  Escenario: Avisar si una planta está junto a la calefacción, bajo el aire o bajo bomba frío/calor activa
    Dado que tengo "Moni" junto a la calefacción en "Salón" y "Potus" bajo bomba frío/calor en "Estudio"
    Cuando la máxima exterior baja de 16 °C se genera un aviso de proximidad a calefacción activa para "Moni" y "Potus"
    Y cuando la máxima exterior supera los 27 °C se genera un aviso de proximidad a aire acondicionado activo para "Potus"

  Escenario: Sugerir bajar o recoger el toldo retráctil según la temperatura exterior
    Dado que "Terraza" tiene toldo retráctil
    Cuando la máxima exterior alcanza o supera 29 °C y el toldo está recogido se sugiere bajarlo
    Y cuando la máxima exterior es de 22 °C o menos y el toldo está bajado se sugiere recogerlo para recuperar luz natural

  Escenario: No recomendar ventilar una estancia sin ventana que se pueda abrir
    Dado que tengo plantas en "Pasillo" (interior, sin ventana que se pueda abrir y con calefacción)
    Cuando la máxima exterior baja de 16 °C se evalúan los consejos de ambiente del día
    Entonces no se genera ningún consejo de ventilación para "Pasillo"

  Escenario: Aviso de helada para plantas de exterior sensibles al frío
    Dado que tengo "Albahaca" (sensible al frío) en "Terraza" (exterior)
    Y que la previsión anuncia temperaturas de 1 °C o inferiores esta noche
    Cuando se evalúan los consejos de ambiente del día
    Entonces se genera un aviso de helada indicando la temperatura mínima prevista y recomendando proteger o meter dentro a "Albahaca"

  Escenario: Colapsar consejos repetidos y marcar consejos como hechos por botón o gesto
    Dado que tengo varias plantas con el mismo consejo en la pantalla "Hoy" y un aviso de ventilación
    Cuando consulto la sección "Consejos" en "Hoy"
    Entonces los avisos iguales se agrupan en una tarjeta colapsable con el listado de plantas afectadas
    Y puedo marcar la ventilación o cualquier consejo como hecho con un botón o deslizando la tarjeta

  Escenario: No mostrar aviso de helada para plantas en interior o resistentes al frío
    Dado que tengo "Moni" en "Salón" (interior) y "Romero" (resistente al frío) en "Terraza" (exterior)
    Y que la previsión anuncia temperaturas bajo cero esta noche
    Cuando se evalúan los consejos de ambiente del día
    Entonces no se genera aviso de helada ni para "Moni" ni para "Romero"

  Escenario: Aviso de ola de calor cuando se prevén temperaturas extremas
    Dado que tengo plantas en "Terraza" (exterior)
    Y que la previsión anuncia temperaturas máximas extremas de ola de calor
    Cuando se evalúan los consejos de ambiente del día
    Entonces se genera un aviso de ola de calor recomendando sombra y vigilancia del sustrato

  Escenario: No duplicar el mismo consejo de ambiente en el mismo día
    Dado que tengo 4 plantas en "Salón" (interior, con ventana y calefacción)
    Cuando la máxima exterior baja de 16 °C se evalúan los consejos de ambiente del día
    Entonces el consejo de ventilar "Salón" aparece una sola vez para esa estancia
