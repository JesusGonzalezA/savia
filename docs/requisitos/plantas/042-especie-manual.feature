# language: es
# Issue: pendiente de crear
@REQ-042 @plantas @e2e @milestone-M3
Característica: Escribir la especie a mano
  Como dueño de plantas
  Quiero poder indicar yo mismo la especie
  Para registrar la planta aunque la identificación falle o ya sepa cómo se llama

  Antecedentes:
    Dado que tengo la estancia "Terraza"

  Escenario: Ninguna candidata me convence y escribo la especie
    Dado que estoy añadiendo una planta y la app me ha propuesto varias especies
    Cuando indico que ninguna es correcta
    Y escribo "Romero"
    Y elijo "Salvia rosmarinus (Romero)" entre las sugerencias
    Entonces la planta queda registrada como "Salvia rosmarinus" (Romero)

  Escenario: Añado una planta sin identificarla por foto
    Cuando añado una planta escribiendo directamente la especie "Romero"
    Y la coloco en la "Terraza"
    Entonces veo el "Romero" en la "Terraza"
    Y puedo añadirle una foto más tarde

  Escenario: Escribo una especie que la app no conoce
    Cuando añado una planta escribiendo la especie "Planta de mi abuela"
    Y la coloco en la "Terraza"
    Entonces la planta se guarda con la especie "Planta de mi abuela"
    Y veo el aviso "No conocemos esta especie, así que no podremos darte consejos de cuidado"

  Escenario: La especie es obligatoria
    Cuando intento añadir una planta sin indicar ninguna especie
    Entonces la planta no se guarda
    Y veo el aviso "Indica la especie o identifícala con una foto"
