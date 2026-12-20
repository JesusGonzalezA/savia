# language: es
# Issue: pendiente de crear
@REQ-003 @casa @dominio @privacidad @milestone-M2
Característica: La ubicación de mi casa se guarda de forma aproximada
  Como dueño de plantas que cuida su privacidad
  Quiero que la app solo guarde una zona aproximada de mi casa
  Para que nadie pueda saber mi dirección exacta, ni siquiera si los datos se filtran

  Esquema del escenario: Las coordenadas se redondean a una zona de unos 1 km
    Dado que mi ubicación exacta es latitud <latitud> y longitud <longitud>
    Cuando creo mi casa con esa ubicación
    Entonces la casa guarda latitud <lat_guardada> y longitud <lon_guardada>

    Ejemplos:
      | latitud  | longitud  | lat_guardada | lon_guardada |
      | 40.41678 | -3.70379  | 40.42        | -3.70        |
      | 41.38706 | 2.17000   | 41.39        | 2.17         |
      | 37.38283 | -5.97317  | 37.38        | -5.97        |

  Escenario: La ubicación exacta nunca se guarda
    Dado que creo mi casa con mi ubicación actual en Madrid
    Cuando la casa queda guardada
    Entonces en los datos de la app solo existe la zona aproximada
    Y no queda guardada ni mi ubicación exacta ni la dirección que escribí

  Escenario: Solo se envía la zona aproximada a los servicios externos
    Dado que mi casa está en la zona aproximada de Madrid
    Cuando la app consulta el tiempo de mi zona
    Entonces solo envía la zona aproximada
    Y nunca envía el nombre de mi casa ni el de mis estancias

  Escenario: La app solo pide ubicación mientras la estoy usando
    Dado que voy a crear mi casa
    Cuando la app me pide permiso de ubicación
    Entonces solo pide acceso mientras uso la app
    Y nunca pide acceso a la ubicación en segundo plano
