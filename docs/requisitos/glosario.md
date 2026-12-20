# Glosario del dominio (Savia)

Términos que usamos siempre igual en los requisitos, en la app y en el código.

| Término | Qué es en Savia |
|---|---|
| **Casa** | Tu vivienda. Tiene un nombre (p. ej. "Mi piso") y una **ubicación aproximada** para consultar el tiempo. En la v1 solo hay una casa. |
| **Ubicación aproximada** | Coordenadas redondeadas a ~1 km (2 decimales de latitud y longitud). Nunca guardamos ni enviamos tu dirección exacta. |
| **Estancia** | Un espacio concreto dentro o fuera de la casa donde hay plantas (p. ej. "Salón", "Terraza"). Define si es **interior o exterior**, **orientación**, **nivel de luz**, si tiene **aire acondicionado**, **calefacción**, **ventana que se puede abrir** y una **humedad percibida** opcional. |
| **Orientación** | Hacia dónde mira la ventana o el espacio exterior: Norte, Sur, Este, Oeste, Noreste, Noroeste, Sureste, Suroeste o "No lo sé". |
| **Nivel de luz** | Cantidad de luz habitual de la estancia: *Poca luz*, *Luz media*, *Mucha luz* o *Sol directo*. |
| **Planta** | Un ejemplar concreto que tienes en casa (p. ej. "Moni"). Pertenece a una **estancia**, tiene una **especie**, una foto principal y su historial de cuidados. |
| **Apodo** | Nombre cariñoso o identificador que le pones a una planta (p. ej. "Moni", "Romero grande"). Si no pones ninguno, se usa el nombre común de la especie. |
| **Especie** | Nombre científico (p. ej. *Monstera deliciosa*) y nombre común (*Costilla de Adán*). Puede venir de la identificación automática o escribirse a mano. |
| **Identificación** | Proceso por el que Pl@ntNet analiza una foto de la planta y devuelve una lista de **especies candidatas** ordenadas por **confianza** (%). |
| **Confianza** | Porcentaje (0–100 %) de seguridad de una especie candidata. Por debajo de un umbral bajo (p. ej. 30 %), la app avisa de que no está segura. |
| **Ficha de cuidados** | Resumen práctico de la especie (luz, riego orientativo, humedad, temperatura, toxicidad para mascotas), generado con Gemini y cacheado por especie para no repetir llamadas. |
| **Clave de IA** | API key personal del usuario (Pl@ntNet o Gemini), guardada cifrada en el Llavero del iPhone y nunca incluida en el código. |
| **Riego (M4)** | Recomendación de **cuándo** y **cuánto** (en ml) regar una planta según su especie, estancia, estación y previsión del tiempo (incluyendo lluvia y evapotranspiración). |
| **Evapotranspiración (ET₀)** | Medida diaria de cuánta agua pierden el suelo y las plantas por evaporación y transpiración según el clima (sol, temperatura, viento y humedad). |
| **Puedes saltártelo** | Sección de la pantalla "Hoy" que agrupa las plantas de exterior cuyo riego se pospone automáticamente por previsión de lluvia. |
| **Diagnóstico (M5)** | Evaluación orientativa en 4 pasos a partir de síntomas y fotos cuando una planta parece enferma o tiene plagas, con hipótesis principal, causas descartadas, pasos concretos y posible ajuste del riego. |
| **Seguimiento** | Revisión programada a los 3, 5 o 7 días de un diagnóstico para comprobar si la planta mejora mediante una **foto de control**. |
| **Foto de control** | Foto tomada el día del seguimiento para compararla lado a lado con la foto inicial del diagnóstico. |
| **Consejo de ambiente (M6)** | Recomendación preventiva según la estancia y la previsión meteorológica: ventilación, aviso de heladas, ola de calor o reubicación por luz e interior/exterior. |
