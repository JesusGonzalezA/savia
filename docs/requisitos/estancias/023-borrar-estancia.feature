# language: es
# Issue: pendiente de crear
@REQ-023 @estancias @e2e @milestone-M2
Característica: Borrar una estancia
  Como dueño de plantas
  Quiero borrar una estancia que ya no uso
  Para mantener mi casa ordenada sin perder plantas por accidente

  Escenario: Borro una estancia vacía
    Dado que tengo la estancia "Trastero" sin plantas
    Cuando pido borrar el "Trastero" y lo confirmo
    Entonces el "Trastero" ya no aparece en mi casa

  Escenario: Al borrar una estancia con plantas, elijo a dónde moverlas
    Dado que tengo las estancias "Salón" y "Dormitorio"
    Y que en el "Salón" tengo una "Monstera deliciosa" y un "Potus"
    Cuando pido borrar el "Salón"
    Y elijo mover sus 2 plantas al "Dormitorio"
    Entonces el "Salón" ya no aparece en mi casa
    Y la "Monstera deliciosa" y el "Potus" están en el "Dormitorio"

  Escenario: Al borrar una estancia con plantas, puedo borrarlas también
    Dado que tengo las estancias "Salón" y "Dormitorio"
    Y que en el "Salón" tengo una "Monstera deliciosa"
    Cuando pido borrar el "Salón" junto con sus plantas
    Y confirmo el aviso "Se borrará 1 planta. Esta acción no se puede deshacer"
    Entonces ya no existen ni el "Salón" ni la "Monstera deliciosa"

  Escenario: Si es la única estancia con plantas, solo puedo borrarlas o cancelar
    Dado que el "Salón" es mi única estancia
    Y que en el "Salón" tengo una "Monstera deliciosa"
    Cuando pido borrar el "Salón"
    Entonces se me ofrece borrar también la planta, crear otra estancia para moverla o cancelar

  Escenario: Me arrepiento y no borro nada
    Dado que en el "Salón" tengo una "Monstera deliciosa"
    Cuando pido borrar el "Salón" pero cancelo
    Entonces el "Salón" y la "Monstera deliciosa" siguen igual
