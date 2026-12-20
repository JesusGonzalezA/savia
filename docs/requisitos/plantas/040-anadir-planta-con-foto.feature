# language: es
# Issue: pendiente de crear
@REQ-040 @plantas @e2e @milestone-M3
Característica: Añadir una planta con una foto
  Como dueño de plantas
  Quiero añadir una planta haciéndole una foto o eligiendo una que ya tengo
  Para registrarla rápidamente sin tener que saber cómo se llama

  Antecedentes:
    Dado que tengo la casa "Mi piso" con las estancias "Salón" y "Terraza"
    Y que tengo configuradas las claves de identificación y de consejos

  Escenario: Añado una planta haciéndole una foto
    Cuando añado una planta haciendo una foto con la cámara
    Y elijo "Monstera deliciosa" entre las especies propuestas
    Y la coloco en el "Salón"
    Entonces veo la "Monstera deliciosa" en el "Salón" con mi foto

  Escenario: Añado una planta con una foto de mi galería
    Cuando añado una planta eligiendo una foto de mi galería
    Y elijo "Salvia rosmarinus" entre las especies propuestas
    Y la coloco en la "Terraza"
    Entonces veo el "Romero" en la "Terraza" con la foto elegida

  Escenario: Solo comparto con la app la foto que elijo
    Cuando añado una planta eligiendo una foto de mi galería
    Entonces la app no me pide acceso a toda mi galería
    Y solo recibe la foto que he elegido

  Escenario: Si no permito usar la cámara, puedo usar la galería
    Dado que no he permitido que la app use la cámara
    Cuando quiero añadir una planta haciendo una foto
    Entonces la app me explica cómo activar la cámara en los ajustes del iPhone
    Y puedo elegir una foto de mi galería en su lugar

  Escenario: No puedo añadir plantas si no tengo estancias
    Dado que tengo la casa "Mi piso" sin estancias
    Cuando quiero añadir una planta
    Entonces la app me pide crear antes una estancia para colocarla

  Escenario: Si abandono el proceso, no se añade nada
    Cuando añado una planta haciendo una foto con la cámara
    Pero cancelo antes de terminar
    Entonces no se ha añadido ninguna planta
