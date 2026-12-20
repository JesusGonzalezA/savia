# language: es
# Issue: pendiente de crear
@REQ-052 @plantas @dominio @privacidad @milestone-M3
Característica: Privacidad de las fotos de mis plantas
  Como dueño de plantas que cuida su privacidad
  Quiero que mis fotos no revelen dónde vivo ni nada más que la planta
  Para usar la identificación sin exponer datos personales

  Escenario: Las fotos se envían sin la ubicación en la que se hicieron
    Dado que hago una foto de mi planta y el iPhone guarda en ella dónde se hizo
    Cuando la app la envía para identificarla
    Entonces la foto enviada no contiene la ubicación ni la fecha ni el modelo del iPhone

  Escenario: Solo se envían las fotos necesarias
    Dado que estoy añadiendo una planta con una foto
    Cuando la app la envía para identificarla
    Entonces solo envía esa foto
    Y no envía ni mi casa, ni mis estancias, ni el apodo de la planta

  Escenario: Para preparar la ficha de cuidados solo se envía la especie
    Dado que tengo "Monsti", una "Monstera deliciosa" en el "Salón"
    Cuando la app prepara su ficha de cuidados
    Entonces solo envía el nombre de la especie "Monstera deliciosa"
    Y no envía ni fotos, ni mi ubicación, ni el apodo

  Escenario: Las fotos de mis plantas se quedan en mi iPhone
    Dado que he añadido plantas con fotos
    Cuando la app guarda las fotos
    Entonces se guardan solo dentro de la app en mi iPhone
    Y no se copian a mi galería sin que yo lo pida
