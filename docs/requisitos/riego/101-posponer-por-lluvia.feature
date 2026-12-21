# language: es
# Issue: #23
@REQ-101 @riego @dominio @milestone-M4
Característica: Posponer el riego por previsión de lluvia
  Como dueño de plantas en exterior e interior
  Quiero que la app posponga el riego solo de las plantas de exterior a las que realmente les llega la lluvia
  Para no ahogarlas ni dejar secas las que están bajo techo

  Escenario: Una planta en exterior al descubierto pospone su riego cuando hay lluvia prevista
    Dado que tengo "Romero" en "Terraza" (exterior, al descubierto) y le toca regarse hoy
    Y que la previsión anuncia lluvia suficiente en las próximas 24 horas
    Cuando se calcula el plan de riego de hoy
    Entonces el riego de "Romero" se pospone por lluvia
    Y se guarda el motivo "Previsión de lluvia"

  Escenario: Una planta en exterior bajo techo o pérgola no pospone su riego por lluvia
    Dado que tengo "Romero" en "Terraza" (exterior, bajo techo o pérgola) y le toca regarse hoy
    Y que la previsión anuncia lluvia intensa en las próximas 24 horas
    Cuando se calcula el plan de riego de hoy
    Entonces el riego de "Romero" se mantiene para hoy sin posponerse

  Escenario: Una llovizna muy débil no pospone el riego en exterior
    Dado que tengo "Romero" en "Terraza" (exterior, al descubierto) y le toca regarse hoy
    Y que la previsión anuncia solo una llovizna insignificante
    Cuando se calcula el plan de riego de hoy
    Entonces el riego de "Romero" se mantiene para hoy sin posponerse

  Escenario: Una planta en interior nunca pospone su riego por lluvia
    Dado que tengo "Moni" en "Salón" (interior) y le toca regarse hoy
    Y que la previsión anuncia lluvia intensa hoy en mi zona
    Cuando se calcula el plan de riego de hoy
    Entonces el riego de "Moni" se mantiene para hoy
    Y no se pospone por lluvia

  Escenario: Al posponer por lluvia se recalcula la próxima fecha de riego
    Dado que tengo "Romero" en "Terraza" (exterior, al descubierto) y su riego de hoy se pospone por lluvia
    Cuando se actualiza su calendario de riego
    Entonces el próximo riego queda fijado para una fecha posterior según la lluvia prevista
