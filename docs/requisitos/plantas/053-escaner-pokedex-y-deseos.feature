# language: es
# Issue: #31
@REQ-053 @plantas @ambiente @e2e @milestone-M6
Característica: Escáner de plantas (Pokédex), catálogo por descubrir, compatibilidad y lista de deseos
  Como aficionado a las plantas que visita viveros y herbolarios
  Quiero escanear especies y desbloquearlas en un catálogo visual que me diga si son de interior o exterior y dónde encajan en mi casa
  Para coleccionar las especies que voy descubriendo y guardar mis favoritas en deseos

  Escenario: Las especies no descubiertas aparecen ensombrecidas y se iluminan al escanearlas
    Dado que tengo registrada mi casa con "Salón" interior luminoso y "Terraza" exterior soleada
    Cuando abro la pestaña "Escáner"
    Entonces veo el catálogo numerado con las especies aún no descubiertas ensombrecidas
    Cuando escaneo una "Monstera deliciosa"
    Entonces la especie queda descubierta a todo color en mi catálogo
    Y veo que su hábitat es "Interior", sus cuidados "Luz indirecta brillante" y dónde encaja en mi casa

  Escenario: Exploro y filtro especies en el catálogo Pokédex
    Cuando abro la pestaña "Escáner"
    Y filtro por "Exterior"
    Entonces veo únicamente especies recomendadas para exterior y puedo buscarlas por nombre común o científico
    Y las especies que ya tengo en casa se muestran desbloqueadas y marcadas

  Escenario: Guardo una especie en deseos y la añado a mis plantas
    Dado que estoy viendo la ficha Pokédex de "Monstera deliciosa"
    Cuando pulso "Guardar en deseos"
    Y filtro el catálogo por "Deseos"
    Entonces veo "Costilla de Adán" desbloqueada a todo color con su estancia recomendada
    Y al pulsar "Añadir a mis plantas" se abre el formulario precargado con esa especie y estancia
