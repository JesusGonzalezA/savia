# language: es
# Issue: pendiente de crear
@REQ-004 @casa @e2e @milestone-M2
Característica: Editar mi casa
  Como dueño de plantas
  Quiero cambiar el nombre o la ubicación de mi casa
  Para corregir errores o reflejar una mudanza

  Antecedentes:
    Dado que tengo la casa "Mi piso" en "Madrid (zona aproximada)"

  Escenario: Cambio el nombre de mi casa
    Cuando cambio el nombre de la casa a "Casa de Madrid"
    Entonces veo la casa "Casa de Madrid"
    Y mis estancias y plantas siguen igual

  Escenario: Me mudo y cambio la ubicación
    Cuando cambio la ubicación de la casa a "Valencia, España"
    Entonces veo la casa "Mi piso" situada en "Valencia (zona aproximada)"
    Y mis estancias y plantas siguen igual

  Escenario: Si dejo el nombre vacío, no se guardan los cambios
    Cuando borro el nombre de la casa y guardo
    Entonces veo el aviso "Ponle un nombre a tu casa"
    Y la casa sigue llamándose "Mi piso"

  Escenario: Si descarto los cambios, la casa queda como estaba
    Cuando cambio el nombre a "Casa de Madrid" pero descarto los cambios
    Entonces la casa sigue llamándose "Mi piso"
