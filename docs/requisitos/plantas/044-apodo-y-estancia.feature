# language: es
# Issue: #17
@REQ-044 @plantas @dominio @milestone-M3
Característica: Apodo, estancia y posición de una planta
  Como dueño de plantas
  Quiero ponerle un apodo a mi planta, colocarla en una estancia e indicar su exposición exacta
  Para reconocerla fácilmente y que la app calcule la luz y el clima real que recibe

  Antecedentes:
    Dado que tengo las estancias "Salón" (interior, con calefacción) y "Terraza" (exterior)

  Escenario: Le pongo un apodo a mi planta
    Cuando añado una "Monstera deliciosa" en el "Salón" con el apodo "Monsti"
    Entonces la planta se muestra como "Monsti"
    Y debajo se ve su especie "Monstera deliciosa"

  Escenario: Sin apodo, la planta se muestra con su nombre común
    Cuando añado una "Salvia rosmarinus" en la "Terraza" sin apodo
    Entonces la planta se muestra como "Romero"

  Escenario: Sin apodo ni nombre común, se muestra la especie
    Cuando añado una "Ctenanthe burle-marxii" en el "Salón" sin apodo
    Y la especie no tiene nombre común conocido
    Entonces la planta se muestra como "Ctenanthe burle-marxii"

  Escenario: Dos plantas de la misma especie se distinguen
    Dado que tengo un "Potus" sin apodo en el "Salón"
    Cuando añado otro "Potus" sin apodo en el "Salón"
    Entonces las veo como "Potus" y "Potus 2"

  Escenario: El apodo tiene un máximo de 30 caracteres
    Cuando intento ponerle a una planta un apodo de 31 caracteres
    Entonces la planta no se guarda
    Y veo el aviso "El apodo puede tener como máximo 30 caracteres"

  Escenario: Toda planta tiene que estar en una estancia
    Cuando intento guardar una "Monstera deliciosa" sin elegir estancia
    Entonces la planta no se guarda
    Y veo el aviso "Elige en qué estancia está la planta"

  Escenario: Elijo la posición y luz de la planta según si está en interior o exterior
    Cuando añado una planta en el "Salón" puedo elegir entre "Pegada a la ventana", "Cerca (1–2 m)" y "Al fondo"
    Y cuando añado una planta en la "Terraza" puedo elegir entre "Al descubierto", "Bajo techo o pérgola" y "Sombra fija"

  Escenario: Calibro ligeramente la luz calculada para una planta concreta
    Dado que una planta tiene una luz calculada en el "Salón"
    Cuando ajusto su calibración de luz a "Más oscura" o "Más luminosa"
    Entonces la luz efectiva de esa planta cambia un nivel respecto al cálculo automático

  Escenario: Indico si una planta está junto a calefacción, bajo el aire o bajo bomba de frío/calor
    Cuando añado una planta en el "Salón" que tiene calefacción
    Entonces puedo indicar "Alejada" o "Junto a calefacción"
    Y si el "Salón" tiene bomba de frío/calor puedo indicar "Bajo bomba frío/calor"
    Y si la muevo a la "Terraza" su exposición a climatización vuelve a "Alejada"

  Escenario: Indico el tamaño de la planta o maceta y si tiene plato de agua
    Cuando añado una planta en el "Salón" puedo elegir tamaño "Pequeña", "Mediana" o "Grande"
    Y puedo activar "Tiene plato de agua" para que la app me avise de vaciar el sobrante
