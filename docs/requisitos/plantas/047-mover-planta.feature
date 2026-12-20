# language: es
# Issue: pendiente de crear
@REQ-047 @plantas @e2e @milestone-M3
Característica: Mover una planta de estancia
  Como dueño de plantas
  Quiero indicar que he cambiado una planta de sitio
  Para que la app tenga en cuenta sus nuevas condiciones

  Antecedentes:
    Dado que tengo las estancias "Salón" y "Terraza"
    Y que tengo un "Romero" en el "Salón"

  Escenario: Muevo una planta a otra estancia
    Cuando muevo el "Romero" a la "Terraza"
    Entonces veo el "Romero" en la "Terraza"
    Y ya no aparece en el "Salón"

  Escenario: La planta conserva sus datos al moverla
    Dado que el "Romero" tiene el apodo "Rome" y una foto
    Cuando muevo a "Rome" a la "Terraza"
    Entonces "Rome" conserva su apodo, su foto, su especie y su ficha de cuidados

  Escenario: Al moverla, me avisa si la nueva estancia no le conviene
    Dado que tengo la estancia "Baño" con poca luz
    Cuando muevo el "Romero" al "Baño"
    Entonces veo el aviso "El Romero necesita sol directo y el Baño tiene poca luz"
    Pero la planta se mueve igualmente si lo confirmo
