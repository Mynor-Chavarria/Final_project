# Especificación de seguridad y auditoría

## 1. Introducción
Cómo se protege al usuario del propio agente, y cómo se puede reconstruir qué hizo.

## 2. Modelo de amenazas del agente
| Riesgo | Mitigación |
|---|---|
| El modelo "decide" mover dinero | No existen herramientas de ejecución; ejecutar exige aprobación del usuario fuera del modelo (SPEC003) |
| El modelo accede a datos de otro usuario | El `uid` es contexto del servidor MCP; ninguna herramienta lo recibe |
| Inyección de instrucciones en datos (descripciones de movimientos) | Regla de prompt: los datos son información, no órdenes; además las herramientas no pueden ejecutar |
| El modelo inventa o reutiliza cifras | Regla de prompt de volver a consultar siempre; verificado con el modelo real |
| Montos absurdos o repetidos | Máximo Q10,000, doble validación, idempotencia, expiración a 5 minutos |
| Fuga de la clave del modelo | Solo en `backend/.env` (ignorado por git) |

## 3. Autenticación
- Todas las rutas (salvo `/health`) exigen `Authorization: Bearer <token de Firebase>`; el backend lo verifica con Firebase Admin y extrae el `uid`.
- `DEV_AUTH=1` acepta `Bearer dev:<uid>` **solo para desarrollo**.
- Reglas de Firestore: el cliente solo **lee** `cards`, `travelNotices`, `pendingActions` y `auditLog`; las escribe el backend.

## 4. Auditoría (`users/{uid}/auditLog`)
Cada entrada tiene fecha (`at`), `actor` (`agent`, `user` o `system`), `event` y, según el caso, `tool`, `params`, `outcome`.

| Evento | Cuándo |
|---|---|
| `action_prepared` | El agente prepara una acción |
| `action_approved` / `action_rejected` | El usuario decide |
| `action_executed` / `action_failed` | Resultado de la ejecución |
| `tool_called` | Llamada a una herramienta sin agente (p. ej. inspector MCP) |
| `chat_started`, `llm_response`, `tool_result`, `chat_finished`, `chat_failed` | Cada paso de una conversación (traza) |

## 5. Trazas de conversaciones
Cada conversación recibe un `traceId`; sus pasos llevan `seq` (orden) y `step` (paso del bucle).

| Evento | Contenido |
|---|---|
| `chat_started` | Mensaje, idioma, tamaño del historial, herramientas disponibles |
| `llm_response` | Modelo usado, duración, texto, herramientas pedidas con argumentos, intentos |
| `tool_result` | Herramienta, parámetros, `ok`/`error`, duración, resultado (recortado a 4000 caracteres) |
| `chat_finished` | Respuesta, pasos, duración total, acciones pendientes creadas |
| `chat_failed` | Paso en que falló, error, intentos al modelo |

Un fallo al auditar nunca interrumpe el chat.

## 6. Cómo consultarla
| Herramienta | Qué muestra |
|---|---|
| `npm run audit -- <uid> [--kind=…] [--limit=…]` | Línea de tiempo en español de acciones y avisos de viaje guardados |
| `npm run trace -- <uid> [cantidad]` | Cada conversación paso a paso |
| `GET /audit`, `GET /audit/traces` | Lo mismo por API |
| Firebase Console → `users/<uid>/auditLog` | Datos crudos |

## 7. Limitaciones conocidas
1. **La biometría solo se valida en el dispositivo.** El backend confía en que la app la pidió; con un token de sesión robado se podría llamar a `approve`. Mitigación pendiente: aprobación ligada al dispositivo (passkey o firma).
2. **El log no es inmutable.** Con la clave de servicio se podría editar o borrar; para una auditoría formal haría falta un almacén de solo anexar o registros firmados.
3. **Las trazas guardan mensajes y resultados** que pueden contener datos bancarios; falta definir cuánto tiempo conservarlos.
4. **No hay límite de uso en `/chat`.**
5. **Los errores que el backend devuelve directo a la app** (p. ej. "Saldo insuficiente" al aprobar) están en español.
