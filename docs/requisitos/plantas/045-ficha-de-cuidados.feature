# language: es
# Issue: pendiente de crear
@REQ-045 @plantas @e2e @milestone-M3
Característica: Ficha de cuidados de la especie
  Como dueño de plantas
  Quiero ver qué necesita mi planta según su especie
  Para cuidarla bien desde el primer día

  Antecedentes:
    Dado que tengo configurada la clave de consejos
    Y que tengo una "Monstera deliciosa" en el "Salón"

  Escenario: Veo la ficha de cuidados de mi planta
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo sus cuidados recomendados:
      | Tema         | Ejemplo de contenido                                      |
      | Luz          | Mucha luz sin sol directo                                 |
      | Riego        | Cuando los primeros 3 cm de tierra estén secos            |
      | Humedad      | Le gusta el ambiente húmedo                               |
      | Temperatura  | Entre 18 y 27 °C. No soporta menos de 10 °C               |
      | Toxicidad    | Tóxica para gatos y perros                                |
    Y veo una nota que indica que los consejos los ha generado una IA y pueden contener errores

  Escenario: La ficha avisa si la estancia no encaja con la especie
    Dado que el "Salón" tiene poca luz
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo el aviso "Esta especie necesita más luz de la que tiene el Salón"

  Escenario: La ficha se guarda y se puede consultar sin conexión
    Dado que ya abrí una vez la ficha de la "Monstera deliciosa"
    Y que ahora no tengo conexión a internet
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo los mismos cuidados recomendados

  Escenario: Sin conexión la primera vez, la ficha se prepara más tarde
    Dado que nunca he abierto la ficha de la "Monstera deliciosa"
    Y que no tengo conexión a internet
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo el mensaje "Prepararemos la ficha cuando tengas conexión"
    Y el resto de datos de la planta se ven con normalidad

  Escenario: El servicio de consejos falla
    Dado que el servicio de consejos no está disponible
    Cuando abro por primera vez la ficha de la "Monstera deliciosa"
    Entonces veo el aviso "No hemos podido preparar la ficha. Inténtalo más tarde"
    Y puedo reintentarlo

  Escenario: Las plantas de la misma especie comparten ficha
    Dado que ya tengo la ficha de la "Monstera deliciosa"
    Cuando añado otra "Monstera deliciosa" en el "Dormitorio"
    Entonces su ficha aparece al momento sin volver a prepararla
