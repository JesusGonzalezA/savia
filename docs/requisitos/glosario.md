# Glosario del dominio (Savia)

Términos que usamos siempre igual en los requisitos, en la app y en el código.

| Término | Qué es en Savia |
|---|---|
| **Casa** | Tu vivienda. Tiene un nombre (p. ej. "Mi piso") y una **ubicación aproximada** para consultar el tiempo. En la v1 solo hay una casa. |
| **Ubicación aproximada** | Coordenadas redondeadas a ~1 km (2 decimales de latitud y longitud). Nunca guardamos ni enviamos tu dirección exacta. |
| **Estancia** | Un espacio concreto dentro o fuera de la casa donde hay plantas (p. ej. "Salón", "Terraza"). Define si es **interior o exterior**, **orientación** (medible con brújula), **despeje del cielo**, y en interior **aire acondicionado** y **calefacción** (con su temperatura habitual), **ventana que se puede abrir** y una **humedad percibida** opcional. En exterior, la humedad se toma del tiempo de tu zona. |
| **Orientación** | Hacia dónde mira la ventana o el espacio exterior: Norte, Sur, Este, Oeste, Noreste, Noroeste, Sureste, Suroeste o "No lo sé". Puede medirse directamente con la brújula del iPhone. |
| **Despeje del cielo** | Cuánto cielo despejado ve la ventana o el espacio exterior: *Despejada*, *Calle o edificios enfrente* o *Patio interior o toldo*. Sirve para calcular la luz real según ubicación, orientación y mes. |
| **Nivel de luz** | Cantidad de luz efectiva calculada (*Poca luz*, *Luz media*, *Mucha luz* o *Sol directo*) a partir de latitud, estación, orientación, despeje del cielo, exposición de la planta y calibración opcional. |
| **Exposición de la planta** | Posición física concreta de cada planta: en interior (*Pegada a la ventana*, *Cerca (1–2 m)*, *Al fondo*) y en exterior (*Al descubierto*, *Bajo techo o pérgola*, *Sombra fija*). En exterior determina también si recibe la lluvia. |
| **Calibración de luz** | Ajuste fino opcional por planta (*Más oscura*, *Automática*, *Más luminosa*) para compensar cortinas, cristales tintados o reflejos. |
| **Proximidad a climatización** | Si una planta de interior está *Alejada*, *Junto a calefacción* o *Bajo el aire acondicionado*. Solo tiene efecto cuando esa climatización está activa según la temperatura exterior. |
| **Planta** | Un ejemplar concreto que tienes en casa (p. ej. "Moni"). Pertenece a una **estancia**, tiene una **especie**, una foto principal y su historial de cuidados. |
| **Apodo** | Nombre cariñoso o identificador que le pones a una planta (p. ej. "Moni", "Romero grande"). Si no pones ninguno, se usa el nombre común de la especie. |
| **Especie** | Nombre científico (p. ej. *Monstera deliciosa*) y nombre común (*Costilla de Adán*). Puede venir de la identificación automática o escribirse a mano. |
| **Identificación** | Proceso por el que Pl@ntNet analiza una foto de la planta y devuelve una lista de **especies candidatas** ordenadas por **confianza** (%). |
| **Confianza** | Porcentaje (0–100 %) de seguridad de una especie candidata. Por debajo de un umbral bajo (p. ej. 30 %), la app avisa de que no está segura. |
| **Ficha de cuidados** | Resumen práctico de la especie (luz, riego orientativo, humedad, temperatura, toxicidad para mascotas). Se resuelve primero desde la **base de datos local de plantas**, luego desde caché persistente local y solo por último con Gemini. |
| **Base de datos local de plantas** | Catálogo integrado en Savia con 36 especies comunes en España (cuidados, riego base y necesidades de luz/frío) que evita consumir llamadas de IA y funciona sin conexión. |
| **Calendario de riego** | Vista mensual dentro de la pestaña "Hoy" que proyecta los próximos riegos de cada planta, marcando cada día con gota y contador, y permitiendo abrir la ficha de cada planta. |
| **Bomba de frío/calor** | Equipo split de interior que actúa como calefacción cuando la máxima exterior baja de 16 °C y como aire acondicionado cuando supera los 27 °C. |
| **Toldo retráctil** | Toldo configurable en estancias (p. ej. terraza) cuyo estado bajado o recogido afecta a la luz calculada de esa estancia y de las estancias interiores vinculadas a su sombra. |
| **Tamaño de maceta** | Escala de la planta/maceta (*Pequeña*, *Mediana* o *Grande*) que ajusta los mililitros y ligeramente el intervalo de riego. |
| **Plato de agua** | Indica si la maceta tiene plato debajo para retener ligeramente el agua y mostrar un recordatorio de vaciar el sobrante. |
| **Comprobación de sustrato** | Pregunta rápida antes de regar (*Seca*, *Algo húmeda*, *Húmeda o mojada*) que permite regar o posponer 2–3 días sin encharcar la planta. |
| **Abono y preventivo antiplagas** | Recordatorios periódicos por estación y ubicación (reposo invernal sin abono; revisión y preventivo de plagas en temporada). |
| **Clave de IA** | API key personal del usuario (Pl@ntNet o Gemini), guardada cifrada en el Llavero del iPhone y nunca incluida en el código. |
| **Riego (M4)** | Recomendación de **cuándo** y **cuánto** (en ml) regar una planta según su especie, estancia, luz calculada, estación, climatización activa y previsión del tiempo (lluvia, humedad y evapotranspiración). |
| **Evapotranspiración (ET₀)** | Medida diaria de cuánta agua pierden el suelo y las plantas por evaporación y transpiración según el clima (sol, temperatura, viento y humedad). |
| **Puedes saltártelo** | Sección de la pantalla "Hoy" que agrupa las plantas de exterior expuestas a la lluvia cuyo riego se pospone automáticamente por previsión de lluvia. |
| **Diagnóstico (M5)** | Evaluación orientativa en 4 pasos a partir de síntomas y fotos cuando una planta parece enferma o tiene plagas, con hipótesis principal, causas descartadas, pasos concretos y posible ajuste del riego. |
| **Seguimiento** | Revisión programada a los 3, 5 o 7 días de un diagnóstico para comprobar si la planta mejora mediante una **foto de control**. |
| **Foto de control** | Foto tomada el día del seguimiento para compararla lado a lado con la foto inicial del diagnóstico. |
| **Consejo de ambiente (M6)** | Recomendación preventiva según la estancia, la posición de la planta y la previsión meteorológica: ventilación (cuando hay climatización activa), proximidad directa a calefacción o aire, aviso de heladas, ola de calor o reubicación por luz calculada e interior/exterior. |
