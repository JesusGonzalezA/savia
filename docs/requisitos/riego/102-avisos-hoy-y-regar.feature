# language: es
# Issue: #24
@REQ-102 @riego @e2e @milestone-M4
Característica: Pantalla Hoy con avisos de riego, calendario y marcar como hecho
  Como dueño de plantas
  Quiero ver cada día qué plantas toca regar, consultar un calendario mensual y marcarlas como regadas
  Para llevar el riego al día y planificar la semana en pocos segundos

  Escenario: Ver la cabecera viva con estación, hora del día, luna y temperaturas
    Dado que tengo registrada mi casa y plantas en Savia
    Cuando abro la pantalla "Hoy"
    Entonces veo una cabecera ilustrada que cambia según la estación y la hora del día
    Y veo la estación actual, la fase lunar con su porcentaje de iluminación y las temperaturas actual, mínima y máxima
    Y todo el contenido encaja dentro del ancho de la pantalla sin recortarse

  Escenario: Ver la lista "Regar hoy" con cantidad en mililitros y estancia
    Dado que tengo "Moni" en "Salón" (250 ml) y "Poto" en "Dormitorio" (150 ml) con riego para hoy
    Cuando abro la pantalla "Hoy"
    Entonces veo en "Regar hoy" a "Moni" en "Salón" con "250 ml"
    Y veo a "Poto" en "Dormitorio" con "150 ml"

  Escenario: Marcar una planta como "Regada" recalcula su próximo riego
    Dado que estoy en la pantalla "Hoy" viendo a "Moni" en "Regar hoy"
    Cuando pulso "Regada" en "Moni"
    Entonces "Moni" desaparece de la lista "Regar hoy"
    Y en la ficha de "Moni" aparece registrada la fecha de hoy y su próximo riego recalculado

  Escenario: Ver, editar o borrar un riego del histórico si me equivoqué
    Dado que marqué por error a "Moni" como regada hoy
    Cuando abro el histórico de riegos en la ficha de "Moni" y borro ese riego o cambio su fecha
    Entonces se actualiza la fecha del último riego y se recalcula su próximo riego automáticamente
    Y si no quedan riegos previos, "Moni" vuelve a aparecer disponible para regar hoy

  Escenario: Marcar todos los riegos pendientes de hoy con un solo botón
    Dado que tengo varias plantas en "Regar hoy"
    Cuando pulso "Regar todas"
    Entonces todas las plantas pendientes quedan registradas como regadas hoy y recalculan su próximo riego

  Escenario: Revisar el sustrato de todas las plantas pendientes de hoy de una vez
    Dado que tengo varias plantas en "Regar hoy"
    Cuando pulso "Revisar todas" y elijo "Algo húmedas" o "Húmedas o mojadas"
    Entonces todas las plantas pendientes se posponen 2 o 3 días respectivamente sin marcarse como regadas
    Y se guarda el evento en el histórico de cada planta para aprender su ritmo real

  Escenario: Comprobar si el sustrato está húmedo antes de regar
    Dado que estoy viendo una planta en "Regar hoy"
    Cuando pulso "¿Húmeda?" y elijo "Algo húmeda" o "Húmeda o mojada"
    Entonces el riego se pospone sin marcar la planta como regada

  Escenario: Cambiar a la vista Calendario y abrir una planta desde un día
    Dado que tengo "Moni" en "Salón" con riego previsto hoy
    Cuando cambio a la vista "Calendario" dentro de "Hoy"
    Entonces veo el mes actual con los días que tienen riego marcados con un icono de gota y contador
    Y los días pasados en los que ya regué aparecen marcados con un icono de verificación y contador
    Y la transición superior del fondo de tierra mantiene el mismo recorte y alineación que en la vista "Hoy"
    Y al pulsar un día veo qué plantas toca regar o ya fueron regadas, su estancia y sus mililitros
    Y al pulsar una planta se abre su ficha mostrando su próximo riego
    Y puedo avanzar o retroceder de mes

  Escenario: Ver recomendaciones de abono y prevención antiplagas
    Dado que tengo plantas en temporada de crecimiento
    Cuando abro la pantalla "Hoy" o la ficha de una planta
    Entonces veo cuándo toca abonar o aplicar preventivo antiplagas y puedo marcarlo como hecho

  Escenario: Ver la sección "Puedes saltártelo" cuando llueve para plantas de exterior
    Dado que tengo "Romero" en "Terraza" (exterior) con riego previsto hoy
    Y que hay previsión de lluvia suficiente para posponerlo
    Cuando abro la pantalla "Hoy"
    Entonces veo a "Romero" en la sección "Puedes saltártelo" con el motivo de lluvia
    Y no aparece como pendiente urgente en "Regar hoy"

  Escenario: Puedo marcar como regada una planta en "Puedes saltártelo" si está bajo techo
    Dado que veo a "Romero" en la sección "Puedes saltártelo" de la pantalla "Hoy"
    Cuando elijo regarla igualmente y pulso "Hecho"
    Entonces se registra el riego de hoy para "Romero"
    Y se recalcula su próxima fecha de riego

  Escenario: Mensaje claro cuando hoy no toca regar ninguna planta
    Dado que ninguna de mis plantas tiene riego previsto para hoy
    Cuando abro la pantalla "Hoy"
    Entonces veo un mensaje indicando que hoy no toca regar ninguna planta
    Y veo cuándo será el próximo riego pendiente
