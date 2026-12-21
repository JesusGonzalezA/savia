# language: es
# Issue: #11
@REQ-001 @casa @e2e @milestone-M2
Característica: Crear mi casa con su ubicación
  Como dueño de plantas
  Quiero registrar mi casa y dónde está
  Para que la app tenga en cuenta el clima de mi zona al cuidar mis plantas

  Escenario: La primera apertura permite crear mi casa directamente sin cambiar de pestaña
    Dado que todavía no tengo ninguna casa registrada
    Cuando abro la aplicación
    Entonces veo la bienvenida de Savia con el botón "Crear mi casa"
    Y puedo completar el alta de mi casa sin ir a la pestaña "Casa"

  Escenario: Creo mi casa usando mi ubicación actual
    Dado que todavía no tengo ninguna casa registrada
    Y que estoy en Madrid
    Cuando creo una casa llamada "Mi piso"
    Y permito que la app use mi ubicación mientras la uso
    Entonces veo la casa "Mi piso" situada en "Madrid (zona aproximada)"
    Y la app me invita a añadir mi primera estancia

  Escenario: Antes de pedir el permiso, la app explica para qué quiere mi ubicación
    Dado que todavía no tengo ninguna casa registrada
    Cuando empiezo a crear mi casa
    Entonces leo que la ubicación solo sirve para conocer el clima de mi zona
    Y que se guarda de forma aproximada, nunca mi dirección exacta

  Escenario: Si no doy permiso de ubicación, puedo escribir mi dirección
    Dado que todavía no tengo ninguna casa registrada
    Cuando creo una casa llamada "Mi piso"
    Y no permito que la app use mi ubicación
    Entonces puedo indicar la ubicación escribiendo una dirección o ciudad
    Y la casa no se crea hasta que indique una ubicación

  Escenario: Indico la ubicación escribiendo la ciudad
    Dado que estoy creando la casa "Mi piso" sin permiso de ubicación
    Cuando escribo "Calle de Alcalá 50, Madrid"
    Y elijo "Madrid, España" entre los resultados
    Entonces veo la casa "Mi piso" situada en "Madrid (zona aproximada)"

  Escenario: La dirección que escribo no se encuentra
    Dado que estoy creando la casa "Mi piso" sin permiso de ubicación
    Cuando escribo "Xyzzy 123"
    Entonces veo el aviso "No encontramos esa dirección. Prueba con tu ciudad o código postal"
    Y la casa todavía no se ha creado

  Escenario: Puedo activar el permiso más tarde desde los ajustes del iPhone
    Dado que denegué el permiso de ubicación anteriormente
    Cuando quiero usar mi ubicación actual para la casa
    Entonces la app me explica cómo activarlo en los ajustes del iPhone
    Y sigo pudiendo escribir la dirección a mano

  Escenario: Sin conexión no se puede buscar una dirección
    Dado que estoy creando la casa "Mi piso" sin permiso de ubicación
    Y que no tengo conexión a internet
    Cuando escribo "Madrid"
    Entonces veo el aviso "Sin conexión. Conéctate para buscar tu dirección"
