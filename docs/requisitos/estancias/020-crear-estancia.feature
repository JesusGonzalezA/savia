# language: es
# Issue: #13
@REQ-020 @estancias @e2e @milestone-M2
Característica: Crear una estancia
  Como dueño de plantas
  Quiero describir cada estancia de mi casa midiendo su orientación con la brújula, el despeje del cielo y su climatización
  Para que la app calcule la luz real y el ambiente en que vive cada planta sin que tenga que adivinarlo

  Antecedentes:
    Dado que tengo la casa "Mi piso" en Madrid

  Escenario: Creo una estancia interior midiendo su orientación con la brújula
    Cuando creo la estancia "Salón", interior, con despeje del cielo "Despejada"
    Y pulso "Medir con la brújula" y la app detecta orientación "Sur"
    Y activo calefacción a 21 °C, aire acondicionado a 24 °C o bomba de frío/calor y una ventana que se puede abrir
    Entonces veo el "Salón" en la lista de estancias de "Mi piso"
    Y su resumen dice "Interior · Sur · Despejada"

  Escenario: Configuro un toldo retráctil y vinculo la estancia interior que recibe su sombra
    Cuando activo "Tiene toldo retráctil" en la "Terraza"
    Y en el "Salón" indico que recibe sombra del toldo de la "Terraza"
    Entonces al marcar el toldo como bajado se reduce la luz calculada tanto en la "Terraza" como en el "Salón"

  Escenario: Creo una estancia exterior sin climatización ni humedad manual
    Cuando creo la estancia "Terraza", exterior, orientada al suroeste, con despeje del cielo "Despejada"
    Entonces veo la "Terraza" en la lista de estancias de "Mi piso"
    Y su resumen dice "Exterior · Suroeste · Despejada"
    Y no se me pregunta por calefacción, aire acondicionado, ventana ni humedad percibida

  Escenario: Si no sé la orientación, puedo indicarlo o elegirla manualmente
    Cuando creo la estancia "Baño", interior, con despeje del cielo "Patio interior o toldo"
    Y indico que no sé su orientación
    Entonces veo el "Baño" con el resumen "Interior · Orientación desconocida · Patio interior o toldo"

  Escenario: La humedad percibida es opcional en interior
    Cuando creo la estancia "Baño", interior, con despeje del cielo "Patio interior o toldo", sin indicar la humedad
    Entonces el "Baño" se guarda sin humedad indicada
    Y puedo indicar más tarde que es "Húmeda"

  Escenario: La app me ayuda a elegir el despeje del cielo y estima la luz automáticamente
    Cuando estoy eligiendo el despeje del cielo de una estancia
    Entonces veo una explicación sencilla de cada opción
      | Despeje                  | Explicación                                                   |
      | Despejada                | Sin edificios ni obstáculos altos delante                     |
      | Calle o edificios enfrente | Edificios enfrente que recortan parte del sol               |
      | Patio interior o toldo   | Patio interior, toldo fijo o muy poca vista del cielo         |
    Y veo la luz estimada ahora calculada según la ubicación, orientación y época del año

  Escenario: Todas las opciones se pueden elegir con VoiceOver
    Dado que uso VoiceOver
    Cuando creo una estancia
    Entonces VoiceOver lee cada opción con su nombre completo, por ejemplo "Orientación: Suroeste, seleccionada"
