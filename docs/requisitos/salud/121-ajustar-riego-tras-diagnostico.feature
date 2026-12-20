# language: es
# Issue: #27
@REQ-121 @salud @riego @e2e @milestone-M5
Característica: Ajustar el plan de riego tras un diagnóstico
  Como dueño de una planta diagnosticada
  Quiero poder aceptar o rechazar el ajuste de riego que sugiere el diagnóstico
  Para adaptar el cuidado de mi planta sin perder el control sobre su calendario

  Escenario: Aceptar el ajuste de riego propuesto por exceso de riego
    Dado que "Moni" tiene un riego programado cada 7 días
    Y que el diagnóstico detecta posible exceso de riego y propone cambiarlo a cada 10 días
    Cuando pulso "Aplicar ajuste" en el resultado del diagnóstico
    Entonces el plan de riego de "Moni" cambia a cada 10 días
    Y su próxima fecha de riego se recalcula con la nueva frecuencia

  Escenario: Rechazar el ajuste de riego mantiene el plan actual
    Dado que "Moni" tiene un riego programado cada 7 días
    Y que el diagnóstico propone cambiarlo a cada 10 días
    Cuando pulso "Mantener mi plan actual"
    Entonces el plan de riego de "Moni" sigue siendo cada 7 días sin cambios

  Escenario: Aceptar el ajuste de riego propuesto por falta de agua
    Dado que "Romero" tiene un riego programado cada 7 días
    Y que el diagnóstico detecta sequedad y propone cambiarlo a cada 4 días
    Cuando pulso "Aplicar ajuste"
    Entonces el plan de riego de "Romero" cambia a cada 4 días
    Y su próxima fecha de riego se actualiza en la pantalla "Hoy"

  Escenario: Sin necesidad de cambio en el riego no se muestra propuesta de ajuste
    Dado que el diagnóstico de "Moni" detecta una plaga sin relación con el riego
    Cuando veo el resultado del diagnóstico
    Entonces veo los pasos recomendados para tratarla
    Y no aparece ninguna propuesta para cambiar el plan de riego
