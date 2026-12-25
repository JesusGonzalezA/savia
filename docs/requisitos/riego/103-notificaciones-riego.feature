# language: es
# Issue: #25
@REQ-103 @riego @e2e @milestone-M4
Característica: Notificaciones locales diarias de riego
  Como dueño de plantas
  Quiero recibir un aviso diario a la hora que yo elija cuando haya plantas que regar
  Para no olvidarme de regarlas sin recibir molestias innecesarias

  Escenario: Activar el aviso diario y elegir cualquier hora y minuto en Ajustes
    Dado que estoy en "Ajustes" y permito las notificaciones en el iPhone
    Cuando activo el aviso diario de riego y elijo las "09:30" con el selector de hora (o un acceso rápido como "09:00")
    Entonces queda guardada la hora elegida para el recordatorio diario
    Y se programa el aviso local para los días con riego pendiente

  Escenario: Recibir un único aviso resumen cuando toca regar hoy
    Dado que tengo el aviso diario activado a las "09:00"
    Y que hoy toca regar 3 plantas
    Cuando llegan las "09:00"
    Entonces recibo una sola notificación indicando que tengo 3 plantas por regar hoy
    Y al tocarla se abre la pantalla "Hoy"

  Escenario: No recibir notificación si hoy no toca regar ninguna planta
    Dado que tengo el aviso diario activado a las "09:00"
    Y que hoy no toca regar ninguna planta
    Cuando llegan las "09:00"
    Entonces no recibo ninguna notificación de riego

  Escenario: Recibir notificación el día que toque regar aunque no haya abierto la app hoy
    Dado que tengo el aviso diario activado a las "09:00"
    Y que hoy no toca regar ninguna planta pero mañana toca regar 2 plantas
    Cuando cierro la app y llega mañana a las "09:00"
    Entonces el sistema dispara la notificación programada indicando que tengo 2 plantas por regar hoy

  Escenario: Desactivar los avisos diarios desde Ajustes
    Dado que tengo el aviso diario de riego activado
    Cuando lo desactivo en "Ajustes"
    Entonces se cancelan las notificaciones diarias pendientes

  Escenario: Si deniego el permiso de notificaciones, la app me explica cómo activarlo
    Dado que denegué el permiso de notificaciones del iPhone
    Cuando intento activar el aviso diario de riego en "Ajustes"
    Entonces veo un mensaje explicando cómo activar las notificaciones en los ajustes del iPhone
    Y la app sigue funcionando con normalidad en la pantalla "Hoy"
