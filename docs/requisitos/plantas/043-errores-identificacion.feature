# language: es
# Issue: #16
@REQ-043 @plantas @e2e @milestone-M3
Característica: Problemas al identificar una planta
  Como dueño de plantas
  Quiero que la app me indique exactamente qué servicio ha fallado y por qué
  Para saber qué hacer y no perder la planta que estoy añadiendo

  Antecedentes:
    Dado que tengo configurada la clave de identificación
    Y que estoy añadiendo una planta con una foto

  Escenario: Sin conexión a internet
    Dado que no tengo conexión a internet
    Cuando la app intenta identificar la foto
    Entonces veo un aviso indicando que no hay conexión con Pl@ntNet
    Y conservo la foto que he hecho

  Escenario: El servicio de identificación no responde o devuelve error
    Dado que Pl@ntNet no está disponible o devuelve un código HTTP de error
    Cuando la app intenta identificar la foto
    Entonces veo un aviso nombrando a Pl@ntNet y el código o detalle del fallo
    Y conservo la foto que he hecho

  Escenario: La foto es demasiado grande para enviarla
    Dado que Pl@ntNet rechaza la foto por tamaño excesivo (HTTP 413)
    Cuando la app intenta identificar la foto
    Entonces veo un aviso indicando que la foto es demasiado grande para Pl@ntNet

  Escenario: La foto no parece una planta
    Dado que la foto es de mi gato o Pl@ntNet devuelve 404 sin especie
    Cuando la app intenta identificar la foto
    Entonces veo un aviso indicando que no se reconoce ninguna planta en la foto
    Y puedo hacer otra foto o escribir la especie

  Escenario: Se ha agotado el límite diario de identificaciones
    Dado que hoy ya he usado todas las identificaciones gratuitas (HTTP 429)
    Cuando la app intenta identificar la foto
    Entonces veo un aviso indicando que Pl@ntNet ha alcanzado su límite de uso

  Escenario: La clave de identificación no es válida
    Dado que la clave de Pl@ntNet guardada ha caducado o es incorrecta (HTTP 401 o 403)
    Cuando la app intenta identificar la foto
    Entonces veo el aviso "La clave de Pl@ntNet no es válida"
    Y puedo ir a Ajustes para cambiarla

  Escenario: Reintento después de recuperar la conexión
    Dado que la identificación falló por falta de conexión
    Cuando recupero la conexión y lo reintento
    Entonces veo las especies propuestas para mi foto
