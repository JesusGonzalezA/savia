# language: es
# Issue: pendiente de crear
@REQ-022 @estancias @e2e @milestone-M2
Característica: Editar una estancia
  Como dueño de plantas
  Quiero cambiar los datos de una estancia
  Para reflejar cambios, como poner un toldo o instalar aire acondicionado

  Antecedentes:
    Dado que tengo la estancia "Salón", interior, orientada al sur, con mucha luz
    Y que en el "Salón" tengo una "Monstera deliciosa"

  Escenario: Cambio el nivel de luz
    Cuando cambio el nivel de luz del "Salón" a "Media"
    Entonces su resumen dice "Interior · Sur · Luz media"
    Y la "Monstera deliciosa" sigue en el "Salón"

  Escenario: Renombro la estancia
    Cuando renombro el "Salón" a "Salón comedor"
    Entonces veo la estancia "Salón comedor" con la "Monstera deliciosa" dentro

  Escenario: No puedo renombrarla con el nombre de otra estancia
    Dado que también tengo la estancia "Terraza"
    Cuando intento renombrar el "Salón" a "Terraza"
    Entonces veo el aviso "Ya tienes una estancia llamada Terraza"
    Y la estancia sigue llamándose "Salón"

  Escenario: Si descarto los cambios, la estancia queda como estaba
    Cuando cambio el nivel de luz del "Salón" a "Poca" pero descarto los cambios
    Entonces su resumen sigue diciendo "Interior · Sur · Mucha luz"
