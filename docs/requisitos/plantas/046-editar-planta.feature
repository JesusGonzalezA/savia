# language: es
# Issue: #19
@REQ-046 @plantas @e2e @milestone-M3
Característica: Editar una planta
  Como dueño de plantas
  Quiero cambiar el apodo, la foto o la especie de una planta
  Para mantener sus datos al día o corregir una identificación equivocada

  Antecedentes:
    Dado que tengo una "Monstera deliciosa" con el apodo "Monsti" en el "Salón"

  Escenario: Cambio el apodo
    Cuando cambio el apodo de "Monsti" a "Costilla"
    Entonces el campo de apodo responde con fluidez al escribir sin bloquear la interfaz
    Y veo la planta "Costilla" en el "Salón"

  Escenario: Cambio la foto principal
    Cuando cambio la foto de "Monsti" por una nueva de la cámara
    Entonces veo a "Monsti" con la foto nueva

  Escenario: Corrijo la especie y la ficha de cuidados se actualiza
    Cuando cambio la especie de "Monsti" a "Monstera adansonii"
    Entonces "Monsti" aparece como "Monstera adansonii"
    Y su ficha de cuidados pasa a ser la de "Monstera adansonii"

  Escenario: Si descarto los cambios, la planta queda como estaba
    Cuando cambio el apodo de "Monsti" a "Costilla" pero descarto los cambios
    Entonces la planta sigue llamándose "Monsti"
