# language: es
# Issue: pendiente de crear
@REQ-002 @casa @dominio @milestone-M2
Característica: Reglas de los datos de la casa
  Como dueño de plantas
  Quiero que la app me avise si los datos de mi casa no son correctos
  Para no guardar una casa incompleta o confusa

  Escenario: El nombre de la casa es obligatorio
    Dado que estoy creando una casa en Madrid
    Cuando dejo el nombre vacío o solo con espacios
    Entonces la casa no se guarda
    Y veo el aviso "Ponle un nombre a tu casa"

  Escenario: Los espacios sobrantes del nombre se eliminan
    Dado que estoy creando una casa en Madrid
    Cuando la llamo "   Mi piso   "
    Entonces la casa se guarda con el nombre "Mi piso"

  Escenario: El nombre de la casa tiene un máximo de 40 caracteres
    Dado que estoy creando una casa en Madrid
    Cuando escribo un nombre de 41 caracteres
    Entonces la casa no se guarda
    Y veo el aviso "El nombre puede tener como máximo 40 caracteres"

  Escenario: Solo hay una casa por ahora
    Dado que ya tengo la casa "Mi piso"
    Cuando intento crear otra casa
    Entonces no se me ofrece crear una segunda casa
    Y puedo editar "Mi piso" en su lugar
