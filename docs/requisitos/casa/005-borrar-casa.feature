# language: es
# Issue: pendiente de crear
@REQ-005 @casa @e2e @privacidad @milestone-M2
Característica: Borrar mi casa
  Como dueño de plantas
  Quiero poder borrar mi casa y todo lo que contiene
  Para empezar de cero o eliminar mis datos de la app

  Antecedentes:
    Dado que tengo la casa "Mi piso" con las estancias "Salón" y "Terraza"
    Y que en el "Salón" tengo una "Monstera deliciosa"

  Escenario: Antes de borrar, la app me avisa de lo que se perderá
    Cuando pido borrar la casa "Mi piso"
    Entonces veo el aviso "Se borrarán 2 estancias y 1 planta. Esta acción no se puede deshacer"
    Y tengo que confirmarlo antes de que se borre nada

  Escenario: Confirmo y se borra todo
    Cuando pido borrar la casa "Mi piso"
    Y lo confirmo
    Entonces ya no tengo ninguna casa
    Y tampoco quedan sus estancias, plantas, fotos ni ubicación
    Y la app me invita a crear una casa nueva

  Escenario: Me arrepiento y no borro nada
    Cuando pido borrar la casa "Mi piso"
    Pero cancelo
    Entonces sigo teniendo la casa "Mi piso" con sus 2 estancias y 1 planta
