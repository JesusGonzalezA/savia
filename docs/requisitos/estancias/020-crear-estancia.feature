# language: es
# Issue: pendiente de crear
@REQ-020 @estancias @e2e @milestone-M2
Característica: Crear una estancia
  Como dueño de plantas
  Quiero describir cada estancia de mi casa: su luz, orientación y ambiente
  Para que la app sepa en qué condiciones vive cada planta

  Antecedentes:
    Dado que tengo la casa "Mi piso" en Madrid

  Escenario: Creo una estancia interior con todos sus datos
    Cuando creo la estancia "Salón", interior, orientada al sur, con mucha luz
    Y indico que tiene calefacción, aire acondicionado y una ventana que se puede abrir
    Entonces veo el "Salón" en la lista de estancias de "Mi piso"
    Y su resumen dice "Interior · Sur · Mucha luz"

  Escenario: Creo una estancia exterior
    Cuando creo la estancia "Terraza", exterior, orientada al suroeste, con sol directo
    Entonces veo la "Terraza" en la lista de estancias de "Mi piso"
    Y su resumen dice "Exterior · Suroeste · Sol directo"
    Y no se me pregunta por calefacción, aire acondicionado ni ventana

  Escenario: Si no sé la orientación, puedo indicarlo
    Cuando creo la estancia "Baño", interior, con poca luz
    Y indico que no sé su orientación
    Entonces veo el "Baño" con el resumen "Interior · Orientación desconocida · Poca luz"

  Escenario: La humedad percibida es opcional
    Cuando creo la estancia "Baño", interior, con poca luz, sin indicar la humedad
    Entonces el "Baño" se guarda sin humedad indicada
    Y puedo indicar más tarde que es "Húmeda"

  Escenario: La app me ayuda a elegir el nivel de luz
    Cuando estoy eligiendo el nivel de luz de una estancia
    Entonces veo una explicación sencilla de cada nivel
      | Nivel       | Explicación                                       |
      | Poca        | Lejos de la ventana, se necesita luz para leer    |
      | Media       | Claridad todo el día, pero el sol no llega directo|
      | Mucha       | Junto a una ventana muy luminosa                  |
      | Sol directo | El sol da de lleno varias horas al día            |

  Escenario: Todas las opciones se pueden elegir con VoiceOver
    Dado que uso VoiceOver
    Cuando creo una estancia
    Entonces VoiceOver lee cada opción con su nombre completo, por ejemplo "Orientación: Suroeste, seleccionada"
