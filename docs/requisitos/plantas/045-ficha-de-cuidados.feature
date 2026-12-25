# language: es
# Issue: #18
@REQ-045 @plantas @e2e @milestone-M3
Característica: Ficha de cuidados de la especie con base de datos local
  Como dueño de plantas
  Quiero ver qué necesita mi planta al instante y sin pagar por llamadas repetidas a la IA
  Para cuidarla bien desde el primer día incluso sin conexión

  Antecedentes:
    Dado que tengo una "Monstera deliciosa" en el "Salón"

  Escenario: Veo la ficha de una especie común desde la base de datos local sin usar IA
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo sus cuidados recomendados al instante:
      | Tema         | Ejemplo de contenido                                      |
      | Hábitat      | Interior                                                  |
      | Luz          | Luz indirecta brillante                                   |
      | Toxicidad    | Tóxica para gatos y perros                                |
    Y veo la nota "Ficha botánica local de Savia."
    Y no se realiza ninguna llamada a Gemini

  Escenario: Una especie no incluida en el catálogo se consulta en Gemini y se guarda localmente
    Dado que tengo configurada la clave de Gemini
    Y que añado una especie rara que no está en la base de datos local
    Cuando abro su ficha por primera vez
    Entonces se consulta a Gemini y la ficha se guarda en la base de datos local de este iPhone
    Y la próxima vez que la abra se carga sin volver a llamar a Gemini

  Escenario: La ficha avisa si la estancia no encaja con la especie
    Dado que el "Salón" tiene poca luz calculada
    Cuando abro la ficha de la "Monstera deliciosa"
    Entonces veo el aviso "Esta especie necesita más luz"

  Escenario: La ficha guardada se puede consultar sin conexión
    Dado que ya abrí una vez la ficha de una especie guardada en caché
    Y que ahora no tengo conexión a internet
    Cuando abro su ficha
    Entonces veo los mismos cuidados recomendados

  Escenario: Si el modelo principal de Gemini está saturado, usa un modelo alternativo automáticamente
    Dado que tengo configurada una clave válida de Gemini
    Y que el modelo principal devuelve saturación temporal (HTTP 503)
    Cuando consulto una ficha o un diagnóstico con Gemini
    Entonces Savia reintenta automáticamente con un modelo alternativo de Gemini
    Y obtengo la respuesta sin error

  Escenario: Si Gemini falla al consultar una especie rara, explica qué ha fallado
    Dado que Gemini no está disponible o la clave no es válida
    Cuando abro por primera vez la ficha de una especie que no está en el catálogo local
    Entonces veo un aviso nombrando a Gemini y el motivo concreto del error
    Y puedo reintentarlo

  Escenario: Las plantas de la misma especie comparten ficha
    Dado que ya tengo la ficha de una especie en el catálogo o en caché local
    Cuando añado otra planta de la misma especie en el "Dormitorio"
    Entonces su ficha aparece al momento sin volver a prepararla
