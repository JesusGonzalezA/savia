# language: es
# Issue: #13
@REQ-024 @estancias @e2e @milestone-M2
Característica: Ver las estancias de mi casa
  Como dueño de plantas
  Quiero ver de un vistazo todas mis estancias, su despeje del cielo y cuántas plantas tiene cada una
  Para orientarme rápidamente en mi casa

  Escenario: Veo mis estancias con su resumen
    Dado que tengo las estancias "Salón" (interior, despejada) con 3 plantas y "Terraza" (exterior, despejada) con 1 planta
    Cuando abro mi casa
    Entonces veo "Salón · 3 plantas" y "Terraza · 1 planta"
    Y cada estancia muestra si es interior o exterior, su orientación, su despeje del cielo y su luz estimada

  Escenario: Si no tengo estancias, la app me invita a crear la primera
    Dado que tengo la casa "Mi piso" sin estancias
    Cuando abro mi casa
    Entonces veo el mensaje "Añade tu primera estancia, por ejemplo el salón o la terraza"

  Escenario: La lista se lee bien con VoiceOver y texto grande
    Dado que uso VoiceOver y el tamaño de texto más grande
    Cuando abro mi casa
    Entonces VoiceOver lee cada estancia como "Salón, interior, despejada, 3 plantas"
    Y ningún texto aparece cortado

  Escenario: Añado una planta directamente desde una estancia
    Dado que tengo la estancia "Salón" en mi casa
    Cuando pulso "Añadir planta" en la tarjeta de "Salón"
    Entonces se abre el formulario de añadir planta con "Salón" ya preseleccionada
    Y al guardarla el contador de "Salón" se actualiza automáticamente
