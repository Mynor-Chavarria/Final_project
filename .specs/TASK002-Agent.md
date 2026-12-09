# Tareas: agente (SPEC002)

## Hechas
- [x] Bucle modelo → herramienta → modelo con máximo 6 pasos.
- [x] Cliente Gemini con tiempo límite de 20 s por llamada y presupuesto de 40 s por paso.
- [x] Conmutación rápida entre modelos (503, 429, 5xx, sin respuesta) con respaldos de familias distintas, configurables con `GEMINI_FALLBACK_MODELS`; sin reintentar el modelo caído.
- [x] Si ningún modelo responde: 503 con mensaje claro en el idioma del usuario (la app lo muestra), no un error interno.
- [x] Prompt con reglas de seguridad, de datos faltantes y de alcance.
- [x] Regla de datos frescos: volver a consultar siempre (12/12 con el modelo real, sin cifras viejas).
- [x] Respuesta en el idioma elegido en la app (`locale` en `POST /chat`); verificado con el modelo real en ambos sentidos.
- [x] Mensajes de respaldo del agente en el idioma del usuario.
- [x] Historial recortado a 10 mensajes; limpieza de la nota antigua que el modelo copiaba (`stripLegacyNote`).
- [x] Trazas paso a paso con `traceId` (SPEC004).
- [x] Límites de entrada validados con `zod`.

## Pendientes
- [ ] Límite de uso por usuario en `/chat` (costo y abuso).
- [ ] Guion de regresión con el modelo real (los de datos frescos, idioma y copia de notas hoy se corren a mano).
- [ ] Evaluar si conviene guardar el historial en el backend en vez de recibirlo de la app.
- [ ] Probar otros proveedores implementando `LlmClient`.
