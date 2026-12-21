# language: es
# Issue: #14
@REQ-022 @estancias @e2e @milestone-M2
Característica: Editar una estancia
  Como dueño de plantas
  Quiero cambiar los datos de una estancia
  Para reflejar cambios, como poner un toldo o ajustar la temperatura de calefacción o aire

  Antecedentes:
    Dado que tengo la estancia "Salón", interior, orientada al sur, con despeje del cielo "Despejada"
    Y que en el "Salón" tengo una "Monstera deliciosa"

  Escenario: Cambio el despeje del cielo al poner un toldo
    Cuando cambio el despeje del cielo del "Salón" a "Patio interior o toldo"
    Entonces su resumen dice "Interior · Sur · Patio interior o toldo"
    Y la "Monstera deliciosa" sigue en el "Salón"

  Escenario: Cambio la temperatura habitual de calefacción
    Dado que el "Salón" tiene calefacción a 21 °C
    Cuando subo la temperatura de calefacción a 23 °C y guardo los cambios
    Entonces el "Salón" muestra calefacción a 23 °C

  Escenario: Renombro la estancia
    Cuando renombro el "Salón" a "Salón comedor"
    Entonces el campo de nombre responde con fluidez al escribir sin bloquear la interfaz
    Y veo la estancia "Salón comedor" con la "Monstera deliciosa" dentro

  Escenario: No puedo renombrarla con el nombre de otra estancia
    Dado que también tengo la estancia "Terraza"
    Cuando intento renombrar el "Salón" a "Terraza"
    Entonces veo el aviso "Ya tienes una estancia llamada Terraza"
    Y la estancia sigue llamándose "Salón"

  Escenario: Si descarto los cambios, la estancia queda como estaba
    Cuando cambio el despeje del cielo del "Salón" a "Patio interior o toldo" pero descarto los cambios
    Entonces su resumen sigue diciendo "Interior · Sur · Despejada"
