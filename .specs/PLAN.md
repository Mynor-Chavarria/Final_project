# Plan (MCP y agente)

Estado a la fecha de esta revisión. Cada fase tiene su spec y su lista de tareas.

| Fase | Contenido | Spec | Tareas | Estado |
|---|---|---|---|---|
| 0 | Arquitectura y fronteras entre MCP, agente y dominio | SPEC000 | TASK000 | Hecha |
| 1 | Servidor MCP: herramientas de lectura y de preparación | SPEC001 | TASK001 | Hecha |
| 2 | Agente: bucle con el modelo, prompt, idioma, historial | SPEC002 | TASK002 | Hecha |
| 3 | Preparar → aprobar con biometría → ejecutar | SPEC003 | TASK003 | Hecha |
| 4 | Seguridad, auditoría y observabilidad paso a paso | SPEC004 | TASK004 | Hecha (con pendientes) |
| 5 | Endurecimiento para producción | SPEC004 | TASK004 | Pendiente |

## Ruta sugerida para lo pendiente
1. **Aprobación ligada al dispositivo** (passkey o firma): hoy el backend confía en que la app validó la biometría.
2. **Límite de uso del chat** por usuario, para controlar costo y abuso del modelo.
3. **Errores del backend en el idioma de la app** (hoy solo lo que redacta el agente y los resúmenes se localizan).
4. **Más herramientas para el agente** (transferencias a terceros/ACH y recargas), siempre en modo *preparar*.
5. **Pruebas de regresión del modelo real** (los guiones de verificación que hoy se corren a mano).
6. **MCP como servicio aparte** (HTTP/SSE o proceso propio) si otro cliente MCP debe usarlo.
7. **Política de retención** de `auditLog` (los mensajes y resultados pueden contener datos bancarios).
