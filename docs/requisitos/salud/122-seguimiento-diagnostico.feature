# language: es
# Issue: #26
@REQ-122 @salud @e2e @milestone-M5
Característica: Seguimiento de un diagnóstico en la pantalla Hoy
  Como dueño de una planta en recuperación
  Quiero recibir un aviso el día del seguimiento para hacer una foto de control
  Para comprobar si la planta mejora comparándola con el día del diagnóstico

  Escenario: Al llegar el día de seguimiento aparece un aviso en la pantalla "Hoy"
    Dado que hace 5 días programé un seguimiento de 5 días para el diagnóstico de "Moni"
    Cuando abro la pantalla "Hoy"
    Entonces veo un aviso de seguimiento pendiente para "Moni"
    Y puedo abrir la revisión directamente desde ese aviso

  Escenario: Hacer una foto de control y comparar la evolución con el diagnóstico inicial
    Dado que abro el aviso de seguimiento de "Moni" desde la pantalla "Hoy"
    Cuando hago una nueva foto de control de "Moni"
    Entonces veo lado a lado la foto inicial del diagnóstico y la nueva foto de control
    Y la foto de control queda guardada en el historial de salud de "Moni"

  Escenario: Marcar la planta como recuperada cierra el seguimiento activo
    Dado que estoy revisando la evolución de "Moni" tras hacer la foto de control
    Cuando marco que "Moni" está recuperada
    Entonces el aviso de seguimiento desaparece de la pantalla "Hoy"
    Y el diagnóstico queda cerrado como resuelto en el historial de "Moni"

  Escenario: Si la planta no mejora puedo programar otra revisión o abrir un nuevo diagnóstico
    Dado que estoy revisando la evolución de "Moni" tras hacer la foto de control
    Cuando indico que "Moni" todavía no mejora
    Entonces puedo elegir entre programar un nuevo seguimiento en 3, 5 o 7 días
    Y también puedo iniciar un nuevo diagnóstico guiado para "Moni"
