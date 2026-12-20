# language: es
# Issue: pendiente de crear
@REQ-049 @plantas @e2e @milestone-M3
Característica: Ver mis plantas por estancia
  Como dueño de plantas
  Quiero ver mis plantas agrupadas por la estancia en la que están
  Para saber de un vistazo qué tengo en cada sitio

  Escenario: Veo mis plantas agrupadas por estancia
    Dado que tengo "Monsti" y un "Potus" en el "Salón"
    Y que tengo un "Romero" en la "Terraza"
    Cuando consulto mis plantas
    Entonces veo el grupo "Salón" con "Monsti" y "Potus"
    Y veo el grupo "Terraza" con "Romero"
    Y cada planta muestra su foto, su nombre y su especie

  Escenario: Dentro de cada estancia, las plantas aparecen por orden alfabético
    Dado que en el "Salón" tengo "Potus", "Calathea" y "Monsti"
    Cuando consulto las plantas del "Salón"
    Entonces aparecen en este orden: "Calathea", "Monsti", "Potus"

  Escenario: Una estancia sin plantas lo indica
    Dado que tengo la estancia "Dormitorio" sin plantas
    Cuando consulto las plantas del "Dormitorio"
    Entonces veo el mensaje "Aún no hay plantas en el Dormitorio"
    Y se me invita a añadir una

  Escenario: VoiceOver describe cada planta
    Dado que uso VoiceOver
    Cuando consulto las plantas del "Salón"
    Entonces VoiceOver lee "Monsti, Monstera deliciosa, en Salón"
    Y las fotos no se leen como imágenes sin descripción
