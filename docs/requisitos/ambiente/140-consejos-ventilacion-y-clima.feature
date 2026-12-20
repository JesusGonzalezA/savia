# language: es
# Issue: #28
@REQ-140 @ambiente @dominio @milestone-M6
Característica: Consejos de ventilación, heladas y olas de calor
  Como dueño de plantas
  Quiero recibir consejos de ambiente según mi estancia y la previsión meteorológica
  Para proteger mis plantas del aire viciado, las heladas y el calor extremo

  Escenario: Recomendar ventilar una estancia interior con ventana y calefacción o aire
    Dado que tengo plantas en "Salón" (interior, con ventana que se puede abrir y con calefacción)
    Cuando se evalúan los consejos de ambiente del día
    Entonces se genera un consejo recomendando ventilar "Salón" unos minutos al día

  Escenario: No recomendar ventilar una estancia sin ventana que se pueda abrir
    Dado que tengo plantas en "Pasillo" (interior, sin ventana que se pueda abrir y con calefacción)
    Cuando se evalúan los consejos de ambiente del día
    Entonces no se genera ningún consejo de ventilación para "Pasillo"

  Escenario: Aviso de helada para plantas de exterior sensibles al frío
    Dado que tengo "Albahaca" (sensible al frío) en "Terraza" (exterior)
    Y que la previsión anuncia temperaturas de 1 °C o inferiores esta noche
    Cuando se evalúan los consejos de ambiente del día
    Entonces se genera un aviso de helada recomendando proteger o meter dentro a "Albahaca"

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
    Cuando se evalúan los consejos de ambiente del día
    Entonces el consejo de ventilar "Salón" aparece una sola vez para esa estancia
