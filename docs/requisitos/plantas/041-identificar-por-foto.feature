# language: es
# Issue: pendiente de crear
@REQ-041 @plantas @e2e @milestone-M3
Característica: Identificar la especie de una planta por su foto
  Como dueño de plantas que no siempre sabe cómo se llaman
  Quiero que la app me proponga de qué especie es mi planta y cómo de segura está
  Para elegir la correcta con confianza

  Antecedentes:
    Dado que tengo configurada la clave de identificación
    Y que estoy añadiendo una planta con una foto de una monstera

  Escenario: Veo las especies candidatas ordenadas por confianza
    Cuando la app identifica la foto
    Entonces veo estas especies propuestas, de más a menos probable:
      | Especie              | Nombre común       | Confianza |
      | Monstera deliciosa   | Costilla de Adán   | 92 %      |
      | Monstera adansonii   | Monstera monkey    | 5 %       |
      | Philodendron bipinnatifidum | Filodendro  | 2 %       |
    Y cada candidata muestra una foto de ejemplo de esa especie

  Escenario: Elijo una de las candidatas
    Cuando la app identifica la foto
    Y elijo "Monstera deliciosa"
    Entonces la planta queda registrada como "Monstera deliciosa" (Costilla de Adán)

  Escenario: La app avisa cuando no está segura
    Dado que la candidata más probable tiene un 18 % de confianza
    Cuando la app identifica la foto
    Entonces veo el aviso "No estamos seguros. Revisa las opciones o escribe la especie"
    Y no hay ninguna candidata elegida de antemano

  Escenario: Se muestran como máximo 5 candidatas
    Dado que el servicio de identificación propone 12 especies
    Cuando la app identifica la foto
    Entonces veo solo las 5 más probables

  Escenario: VoiceOver lee la especie y la confianza de cada candidata
    Dado que uso VoiceOver
    Cuando la app identifica la foto
    Entonces VoiceOver lee "Monstera deliciosa, Costilla de Adán, 92 por ciento de confianza"
    Y la confianza no depende solo del color para entenderse

  Escenario: Veo de dónde viene la identificación
    Cuando la app identifica la foto
    Entonces veo que la identificación la ha hecho Pl@ntNet
