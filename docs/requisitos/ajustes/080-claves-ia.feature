# language: es
# Issue: pendiente de crear
@REQ-080 @ajustes @e2e @privacidad @milestone-M3
Característica: Gestionar mis claves de IA en Ajustes
  Como dueño de plantas que usa sus propias cuentas de IA
  Quiero guardar, cambiar y borrar mis claves de Pl@ntNet y Gemini desde Ajustes
  Para que la app pueda identificar y dar consejos sin que las claves estén en el código

  Escenario: Guardo mi clave de Pl@ntNet y aparece oculta
    Dado que no tengo guardada ninguna clave de Pl@ntNet
    Cuando entro en Ajustes y pego mi clave de Pl@ntNet
    Entonces la clave queda guardada de forma cifrada en el Llavero del iPhone
    Y en pantalla solo veo los últimos 4 caracteres con el estado "Activa"

  Escenario: Guardo mi clave de Gemini y aparece oculta
    Dado que no tengo guardada ninguna clave de Gemini
    Cuando entro en Ajustes y pego mi clave de Gemini
    Entonces la clave queda guardada de forma cifrada en el Llavero del iPhone
    Y en pantalla solo veo los últimos 4 caracteres con el estado "Activa"

  Escenario: No puedo guardar una clave vacía o solo con espacios
    Dado que estoy en Ajustes editando la clave de Pl@ntNet
    Cuando intento guardar una clave vacía
    Entonces veo el aviso "Introduce una clave válida"
    Y no se guarda nada

  Escenario: Reemplazo una clave existente por otra
    Dado que tengo guardada una clave de Gemini terminada en "c91d"
    Cuando entro en Ajustes y guardo una nueva clave terminada en "99ab"
    Entonces en pantalla veo los últimos 4 caracteres "99ab"
    Y la clave anterior deja de existir en el Llavero

  Escenario: Borro una clave guardada
    Dado que tengo guardada una clave de Pl@ntNet
    Cuando entro en Ajustes y elijo borrar la clave de Pl@ntNet
    Y confirmo que quiero borrarla
    Entonces la clave se elimina del Llavero del iPhone
    Y en pantalla aparece como "Sin configurar"

  Escenario: VoiceOver no lee la clave completa en voz alta
    Dado que uso VoiceOver
    Y que tengo guardada una clave de Gemini terminada en "c91d"
    Cuando recorro la sección de Claves de IA en Ajustes
    Entonces VoiceOver lee "Gemini, activa, terminada en c 9 1 d"
    Y nunca pronuncia la clave completa
