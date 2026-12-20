# Política de privacidad de Savia

*Última actualización: 20 de diciembre de 2026*

Savia está diseñada bajo el principio de **privacidad por defecto y minimización de datos (RGPD)**.

## 1. Qué datos se guardan y dónde
- Tu casa, estancias, plantas, fotos, historial de riegos y diagnósticos se almacenan **exclusivamente en tu dispositivo** mediante **SwiftData**.
- Savia **no tiene servidores propios, ni analíticas, ni rastreadores, ni publicidad** (`NSPrivacyTracking = false`).
- Tus API keys personales de **Pl@ntNet** y **Gemini** se guardan cifradas en el **Llavero de iOS** y nunca salen hacia terceros distintos de sus respectivas APIs.

## 2. Qué datos salen de tu dispositivo (y solo cuando tú usas esa función)
- **Ubicación aproximada → Open-Meteo (clima):** el permiso de CoreLocation es únicamente *"mientras se usa"*. Las coordenadas se redondean a **~1 km (2 decimales)** antes de guardarse y antes de consultar la previsión meteorológica. Nunca guardamos ni enviamos tu dirección exacta.
- **Foto limpia → Pl@ntNet (identificación):** antes de enviar cualquier foto se eliminan todos los metadatos **EXIF/GPS/dispositivo**. Nunca se envía tu ubicación, nombre de casa, estancia ni apodo.
- **Especie / síntomas / fotos limpias → Gemini (ficha de cuidados y doctor):**
  - Para la ficha de cuidados se envía únicamente el nombre científico de la especie.
  - Para el doctor se envían la especie, los síntomas elegidos, tu nota opcional y las fotos ya limpiadas de EXIF/GPS.
  - Ten en cuenta que en el nivel gratuito de Gemini AI Studio, Google puede utilizar las consultas para mejorar sus modelos.

## 3. Tus derechos (acceso, portabilidad y borrado)
- **Exportar mis datos:** desde *Ajustes → Privacidad → Exportar mis datos* puedes descargar en cualquier momento una copia JSON legible.
- **Borrar todos mis datos:** desde *Ajustes → Privacidad → Borrar todos mis datos* puedes eliminar de forma irreversible toda la información local de la app.

## 4. Contacto y código fuente
El código de Savia es público para auditoría en `https://github.com/JesusGonzalezA/savia`.
