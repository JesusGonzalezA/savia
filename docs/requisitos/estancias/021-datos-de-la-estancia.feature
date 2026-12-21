# language: es
# Issue: #13
@REQ-021 @estancias @dominio @milestone-M2
Característica: Reglas de los datos de una estancia
  Como dueño de plantas
  Quiero que la app no me deje guardar estancias incompletas o repetidas
  Para que los consejos de cuidado se basen en datos fiables

  Antecedentes:
    Dado que tengo la casa "Mi piso" con la estancia "Salón"

  Escenario: El nombre es obligatorio
    Cuando intento guardar una estancia con el nombre vacío o solo con espacios
    Entonces la estancia no se guarda
    Y veo el aviso "Ponle un nombre a la estancia"

  Escenario: No puede haber dos estancias con el mismo nombre en la casa
    Cuando intento crear otra estancia llamada "salón"
    Entonces la estancia no se guarda
    Y veo el aviso "Ya tienes una estancia llamada Salón"

  Escenario: El nombre tiene un máximo de 30 caracteres
    Cuando intento guardar una estancia con un nombre de 31 caracteres
    Entonces la estancia no se guarda
    Y veo el aviso "El nombre puede tener como máximo 30 caracteres"

  Escenario: El nombre y si es interior o exterior son obligatorios
    Cuando intento guardar la estancia "Cocina" sin indicar si es interior o exterior
    Entonces la estancia no se guarda
    Y veo qué datos me faltan por indicar

  Esquema del escenario: Conversión de grados de la brújula a orientación
    Cuando la brújula mide <grados> grados
    Entonces la orientación resultante es "<orientación>"

    Ejemplos:
      | grados | orientación |
      | 0      | Norte       |
      | 45     | Noreste     |
      | 90     | Este        |
      | 135    | Sureste     |
      | 180    | Sur         |
      | 225    | Suroeste    |
      | 270    | Oeste       |
      | 315    | Noroeste    |

  Esquema del escenario: Orientaciones válidas
    Cuando creo la estancia "Dormitorio" con orientación <orientación>
    Entonces la estancia se guarda con la orientación "<se muestra como>"

    Ejemplos:
      | orientación | se muestra como          |
      | N           | Norte                    |
      | S           | Sur                      |
      | E           | Este                     |
      | O           | Oeste                    |
      | NE          | Noreste                  |
      | NO          | Noroeste                 |
      | SE          | Sureste                  |
      | SO          | Suroeste                 |
      | no lo sé    | Orientación desconocida  |

  Esquema del escenario: Combinaciones de orientación que no tienen sentido
    Cuando intento crear la estancia "Dormitorio" con orientación <orientación>
    Entonces la estancia no se guarda

    Ejemplos:
      | orientación |
      | Norte y Sur |
      | Este y Oeste|

  Escenario: Las estancias exteriores no tienen calefacción, aire acondicionado, bomba de frío/calor, ventana ni humedad percibida
    Dado que la estancia "Cocina" es interior y tiene calefacción, bomba de frío/calor, ventana y humedad "Seca"
    Cuando la cambio a exterior
    Entonces la "Cocina" queda sin calefacción, sin aire acondicionado, sin bomba de frío/calor, sin ventana y sin humedad percibida

  Escenario: La bomba de frío/calor cuenta como calefacción en invierno y aire en verano
    Dado que el "Salón" es interior y tiene bomba de frío/calor
    Entonces se activa como calefacción si la máxima exterior baja de 16 °C y como aire si supera los 27 °C

  Escenario: La temperatura de climatización se mantiene en un rango razonable
    Cuando configuro la calefacción en 30 °C y el aire acondicionado en 12 °C
    Entonces la calefacción queda limitada a 26 °C y el aire acondicionado a 19 °C

  Esquema del escenario: Valores de humedad percibida en interior
    Cuando creo la estancia "Baño" interior con humedad percibida <humedad>
    Entonces la estancia se guarda con humedad "<humedad>"

    Ejemplos:
      | humedad      |
      | Seca         |
      | Normal       |
      | Húmeda       |
      | Sin indicar  |
