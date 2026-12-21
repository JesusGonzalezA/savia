# language: es
# Issue: #31
@REQ-053 @plantas @ambiente @e2e @milestone-M6
Característica: Escáner de plantas (Pokédex), compatibilidad con mi casa y lista de deseos
  Como aficionado a las plantas que visita viveros y herbolarios
  Quiero escanear o buscar especies para conocer sus cuidados, si son de interior o exterior y en qué estancia encajan
  Para decidir qué comprar y guardar mis favoritas en una lista de deseos

  Escenario: Escaneo una planta y veo su hábitat, cuidados y estancia recomendada
    Dado que tengo registrada mi casa con "Salón" interior luminoso y "Terraza" exterior soleada
    Cuando abro la pestaña "Escáner" y escaneo una "Monstera deliciosa"
    Entonces veo que su hábitat es "Interior"
    Y veo sus cuidados recomendados "Luz indirecta brillante"
    Y veo que en "Salón" encaja bien mientras que "Terraza" aparece como "No recomendada"

  Escenario: Exploro y filtro especies en la Pokédex botánica
    Cuando abro la pestaña "Escáner" en el modo "Pokédex"
    Y filtro por "Exterior"
    Entonces veo únicamente especies recomendadas para exterior y puedo buscarlas por nombre común o científico
    Y las especies que ya tengo en casa se muestran marcadas

  Escenario: Guardo una especie en la lista de deseos y la paso a mi casa
    Dado que estoy viendo la ficha Pokédex de "Monstera deliciosa"
    Cuando pulso "Guardar en deseos"
    Y abro la sección "Deseos" del "Escáner"
    Entonces veo "Costilla de Adán" con su estancia recomendada "Salón"
    Y al pulsar "Añadir a mi casa" se abre el formulario precargado con esa especie y estancia
