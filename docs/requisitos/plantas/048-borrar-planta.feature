# language: es
# Issue: pendiente de crear
@REQ-048 @plantas @e2e @privacidad @milestone-M3
Característica: Borrar una planta
  Como dueño de plantas
  Quiero borrar una planta que ya no tengo
  Para que mi lista refleje solo las plantas que cuido

  Antecedentes:
    Dado que tengo una "Monstera deliciosa" con el apodo "Monsti" en el "Salón"

  Escenario: Borro una planta tras confirmarlo
    Cuando pido borrar a "Monsti"
    Y confirmo el aviso "Se borrará Monsti y sus fotos. Esta acción no se puede deshacer"
    Entonces "Monsti" ya no aparece en el "Salón"
    Y sus fotos se han borrado de la app

  Escenario: Me arrepiento y no la borro
    Cuando pido borrar a "Monsti" pero cancelo
    Entonces "Monsti" sigue en el "Salón"

  Escenario: Borrar una planta no borra las fotos de mi galería
    Dado que la foto de "Monsti" la elegí de mi galería
    Cuando borro a "Monsti"
    Entonces la foto original sigue en la galería de mi iPhone
