# language: es
# Issue: #22
@REQ-104 @riego @dominio @privacidad @milestone-M4
Característica: Consulta del tiempo con Open-Meteo y degradación sin conexión
  Como dueño de plantas que cuida su privacidad
  Quiero que la app consulte la previsión del tiempo solo con mi zona aproximada y siga funcionando sin internet
  Para ajustar el riego al clima real sin exponer mi dirección ni quedarme sin avisos

  Escenario: La consulta del tiempo usa solo la ubicación aproximada de la casa
    Dado que mi casa está guardada en la zona aproximada de Madrid (40.42, -3.70)
    Cuando la app consulta la previsión del tiempo
    Entonces solo envía esas coordenadas redondeadas a ~1 km
    Y nunca envía mi dirección exacta, el nombre de mi casa ni mis plantas

  Escenario: La previsión aporta lluvia, temperatura y evapotranspiración (ET₀)
    Dado que mi casa tiene ubicación aproximada y hay conexión a internet
    Cuando la app actualiza el tiempo de mi zona
    Entonces obtiene la lluvia prevista, la temperatura y la evapotranspiración (ET₀)
    Y guarda una copia local con la fecha de actualización

  Escenario: Sin conexión se usa la última previsión guardada si es reciente
    Dado que no tengo conexión a internet
    Y que la app guardó una previsión del tiempo hace menos de 24 horas
    Cuando se calcula el riego de mis plantas
    Entonces se utiliza esa última previsión guardada

  Escenario: Sin conexión ni previsión reciente se aplica el cálculo base estacional
    Dado que no tengo conexión a internet
    Y que no existe ninguna previsión guardada reciente
    Cuando se calcula el riego de mis plantas
    Entonces se calcula el riego usando la estación del año y los datos de cada especie y estancia
    Y no se bloquea la pantalla de riego

  Escenario: Un error temporal del servicio del tiempo no impide calcular el riego
    Dado que el servicio del tiempo responde con un error temporal
    Cuando la app actualiza el plan de riego
    Entonces recurre a la última previsión reciente o al cálculo base estacional
    Y el usuario sigue viendo su lista de riegos sin bloqueos
