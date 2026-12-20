# language: es
# Issue: pendiente de crear
@REQ-043 @plantas @e2e @milestone-M3
Característica: Problemas al identificar una planta
  Como dueño de plantas
  Quiero que la app me explique claramente qué ha fallado al identificar
  Para saber qué hacer y no perder la planta que estoy añadiendo

  Antecedentes:
    Dado que tengo configurada la clave de identificación
    Y que estoy añadiendo una planta con una foto

  Escenario: Sin conexión a internet
    Dado que no tengo conexión a internet
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "Sin conexión. Puedes reintentarlo o escribir la especie"
    Y conservo la foto que he hecho

  Escenario: El servicio de identificación no responde
    Dado que el servicio de identificación no está disponible
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "No hemos podido identificarla ahora. Puedes reintentarlo o escribir la especie"
    Y conservo la foto que he hecho

  Escenario: La foto no parece una planta
    Dado que la foto es de mi gato
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "No reconocemos ninguna planta. Prueba con una foto más cercana de las hojas o la flor"
    Y puedo hacer otra foto

  Escenario: La foto está demasiado oscura o borrosa
    Dado que la foto está muy borrosa
    Cuando la app intenta identificar la foto
    Entonces veo un consejo para hacer una foto mejor
    Y puedo hacer otra foto o escribir la especie

  Escenario: Se ha agotado el límite diario de identificaciones
    Dado que hoy ya he usado todas las identificaciones gratuitas
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "Has llegado al límite de identificaciones de hoy. Escribe la especie o vuelve mañana"

  Escenario: La clave de identificación no es válida
    Dado que la clave de identificación guardada ha caducado o es incorrecta
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "La clave de Pl@ntNet no es válida"
    Y puedo ir a Ajustes para cambiarla

  Escenario: Reintento después de recuperar la conexión
    Dado que la identificación falló por falta de conexión
    Cuando recupero la conexión y lo reintento
    Entonces veo las especies propuestas para mi foto
