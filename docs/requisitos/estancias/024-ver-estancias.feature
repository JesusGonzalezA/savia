# language: es
# Issue: pendiente de crear
@REQ-024 @estancias @e2e @milestone-M2
Característica: Ver las estancias de mi casa
  Como dueño de plantas
  Quiero ver de un vistazo todas mis estancias y cuántas plantas tiene cada una
  Para orientarme rápidamente en mi casa

  Escenario: Veo mis estancias con su resumen
    Dado que tengo las estancias "Salón" con 3 plantas y "Terraza" con 1 planta
    Cuando abro mi casa
    Entonces veo "Salón · 3 plantas" y "Terraza · 1 planta"
    Y cada estancia muestra si es interior o exterior y su nivel de luz

  Escenario: Si no tengo estancias, la app me invita a crear la primera
    Dado que tengo la casa "Mi piso" sin estancias
    Cuando abro mi casa
    Entonces veo el mensaje "Añade tu primera estancia, por ejemplo el salón o la terraza"

  Escenario: La lista se lee bien con VoiceOver y texto grande
    Dado que uso VoiceOver y el tamaño de texto más grande
    Cuando abro mi casa
    Entonces VoiceOver lee cada estancia como "Salón, interior, mucha luz, 3 plantas"
    Y ningún texto aparece cortado
