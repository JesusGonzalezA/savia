# language: es
# Issue: #26
@REQ-120 @salud @e2e @privacidad @milestone-M5
Característica: Flujo guiado de doctor de plantas en 4 pasos
  Como dueño de una planta que parece enferma o tiene plagas
  Quiero seguir un asistente paso a paso con síntomas y fotos
  Para obtener un diagnóstico orientativo, pasos concretos y un seguimiento sin exponer mis datos personales

  Escenario: Completar el diagnóstico guiado en 4 pasos con resultado orientativo
    Dado que abro el doctor desde la ficha de mi planta "Moni" con la clave de IA configurada
    Cuando en el paso 1 elijo "Hojas amarillas" y escribo "Desde hace 4 días"
    Y en el paso 2 añado 2 fotos de la planta y solicito el análisis
    Entonces en el paso 3 veo la hipótesis principal con su confianza, las causas descartadas y pasos concretos
    Y veo un aviso claro de que el diagnóstico es orientativo
    Y puedo avanzar al paso 4 para programar el seguimiento

  Escenario: Cámara guiada en una sola sesión para las 3 fotos del doctor
    Dado que estoy en el paso 2 de fotos del doctor para "Moni"
    Cuando abro la cámara guiada
    Entonces hago las fotos de "Plano general", "Hoja de cerca" y "Tierra y tallos" sin cerrar la cámara entre tomas
    Y veo instrucciones claras en pantalla para cada foto y una tira con las miniaturas capturadas
    Y puedo revisar a pantalla completa, repetir o borrar cualquier foto antes de analizar

  Escenario: Las fotos se envían sin ubicación ni metadatos EXIF ni datos personales
    Dado que añado entre 1 y 3 fotos con ubicación GPS en el paso 2 del doctor
    Cuando la app envía la consulta para analizar la planta
    Entonces elimina los metadatos EXIF y la ubicación de todas las fotos antes de enviarlas
    Y solo envía las fotos, la especie y los síntomas elegidos, sin mi casa ni mi ubicación

  Escenario: No puedo enviar el diagnóstico sin elegir al menos un síntoma ni añadir fotos
    Dado que estoy en el flujo guiado del doctor para "Moni"
    Cuando intento avanzar al paso 2 sin elegir ningún síntoma
    Entonces no puedo continuar hasta seleccionar al menos un síntoma
    Y en el paso 2 debo añadir entre 1 y 3 fotos antes de solicitar el análisis

  Escenario: Programar una revisión de seguimiento en 3, 5 o 7 días en el paso 4
    Dado que estoy en el paso 4 tras ver el diagnóstico de "Moni"
    Cuando elijo programar el seguimiento en "5 días" y guardo
    Entonces el diagnóstico queda guardado en el historial de "Moni"
    Y queda programada una revisión de seguimiento para dentro de 5 días

  Escenario: Sin conexión o ante un error del servicio puedo reintentar sin perder datos
    Dado que he elegido síntomas y fotos en el doctor de "Moni"
    Y que no tengo conexión a internet o el servicio de diagnóstico falla
    Cuando solicito el análisis
    Entonces veo un aviso claro explicando el problema y un botón para reintentar
    Y conservo los síntomas, la nota y las fotos que ya había añadido

  Escenario: Si falta la clave de IA, la app guía a configurarla en Ajustes
    Dado que no tengo configurada la clave de IA de Gemini en "Ajustes"
    Cuando abro el doctor desde la ficha de "Moni"
    Entonces veo un aviso indicando que necesito configurar la clave de IA
    Y tengo un acceso directo para ir a "Ajustes"
