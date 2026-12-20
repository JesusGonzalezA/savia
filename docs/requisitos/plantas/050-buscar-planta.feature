# language: es
# Issue: pendiente de crear
@REQ-050 @plantas @e2e @milestone-M3
Característica: Buscar una planta
  Como dueño de plantas con muchas plantas
  Quiero buscar una planta por su nombre
  Para encontrarla rápido sin recorrer todas las estancias

  Antecedentes:
    Dado que tengo "Monsti" (Monstera deliciosa) en el "Salón"
    Y que tengo un "Romero" (Salvia rosmarinus) en la "Terraza"

  Esquema del escenario: Encuentro una planta por apodo, nombre común o especie
    Cuando busco "<texto>"
    Entonces veo "<planta>" en "<estancia>" entre los resultados

    Ejemplos:
      | texto     | planta | estancia |
      | monsti    | Monsti | Salón    |
      | costilla  | Monsti | Salón    |
      | rosmarin  | Romero | Terraza  |
      | romero    | Romero | Terraza  |

  Escenario: La búsqueda no distingue tildes ni mayúsculas
    Dado que tengo una "Ctenanthe" con el apodo "Pequeñín" en el "Salón"
    Cuando busco "PEQUENIN"
    Entonces veo "Pequeñín" entre los resultados

  Escenario: No hay resultados
    Cuando busco "Cactus"
    Entonces veo el mensaje "No tienes ninguna planta que coincida con Cactus"

  Escenario: La búsqueda funciona sin conexión
    Dado que no tengo conexión a internet
    Cuando busco "romero"
    Entonces veo "Romero" en "Terraza" entre los resultados
