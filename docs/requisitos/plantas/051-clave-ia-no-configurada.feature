# language: es
# Issue: pendiente de crear
@REQ-051 @plantas @ajustes @e2e @milestone-M3
Característica: Aviso cuando falta una clave de IA
  Como dueño de plantas
  Quiero que la app me lleve a configurar las claves cuando falten
  Para poder identificar plantas y ver sus cuidados sin perderme

  Escenario: Sin clave de identificación, la app me lleva a Ajustes
    Dado que no tengo guardada la clave de Pl@ntNet
    Cuando añado una planta con una foto
    Entonces veo el mensaje "Para identificar plantas necesitas una clave de Pl@ntNet"
    Y puedo ir directamente a Ajustes para pegarla
    Y puedo seguir escribiendo la especie a mano

  Escenario: Al volver de Ajustes, sigo donde lo dejé
    Dado que fui a Ajustes desde el aviso mientras añadía una planta con foto
    Cuando guardo la clave de Pl@ntNet y vuelvo
    Entonces la app identifica la foto que ya había hecho

  Escenario: Sin clave de consejos, la ficha me lleva a Ajustes
    Dado que no tengo guardada la clave de Gemini
    Y que tengo una "Monstera deliciosa" en el "Salón"
    Cuando abro su ficha de cuidados
    Entonces veo el mensaje "Para ver los cuidados necesitas una clave de Gemini"
    Y puedo ir directamente a Ajustes para pegarla

  Escenario: Sin claves, el resto de la app funciona con normalidad
    Dado que no tengo guardada ninguna clave
    Cuando gestiono mi casa, mis estancias y mis plantas
    Entonces puedo hacerlo todo salvo identificar por foto y ver la ficha de cuidados
