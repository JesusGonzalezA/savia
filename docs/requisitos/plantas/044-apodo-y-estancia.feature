# language: es
# Issue: pendiente de crear
@REQ-044 @plantas @dominio @milestone-M3
Característica: Apodo y estancia de una planta
  Como dueño de plantas
  Quiero ponerle un apodo a mi planta y colocarla en una estancia
  Para reconocerla fácilmente y que la app sepa en qué condiciones vive

  Antecedentes:
    Dado que tengo las estancias "Salón" y "Terraza"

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
