# Backend del asistente (MCP + Gemini)

Servidor Node/TypeScript que expone herramientas bancarias vía **MCP** y las orquesta con **Gemini** (function calling). La app Flutter solo habla con la API HTTP.

```
Flutter ──HTTP + Firebase ID token──▶ API (Express)
                                        ├─ Agente (Gemini) ──MCP──▶ Servidor MCP (tools)
                                        └─ POST /actions/:id/approve (fuera del alcance del LLM)
                                                         │
                                                      Firestore
```

## Seguridad del diseño
- Las tools MCP **solo leen o preparan**. Ninguna mueve dinero.
- Preparar crea una *acción pendiente* (vence en 5 min). Ejecutarla requiere `POST /actions/:id/approve`, que la app llama solo tras la biometría del usuario.
- El `uid` lo toma el servidor del token de Firebase; el LLM nunca lo ve ni lo envía.
- Todas las validaciones (saldo, monto máximo Q10,000, propiedad de cuentas, fechas) se hacen en el servidor, al preparar y de nuevo al aprobar. La ejecución es transaccional e idempotente.
- Todo queda en `users/{uid}/auditLog`.
- Limitación: `local_auth` valida en el dispositivo; el backend confía en que la app solo llama a `approve` tras la biometría. Para producción habría que ligar la aprobación a una llave del dispositivo (passkey/firma).

## Tools MCP
| Tool | Tipo |
|---|---|
| `get_accounts`, `get_movements`, `list_cards`, `get_card_movements`, `list_service_providers` | Lectura |
| `prepare_travel_notice`, `prepare_deposit`, `prepare_service_payment`, `prepare_card_block` | Preparación |

## Auditoría paso a paso
Cada conversación con el agente genera un `traceId` y deja en `users/{uid}/auditLog` estos pasos, en orden (`seq`):

| Evento | Contenido |
|---|---|
| `chat_started` | Mensaje del usuario, tamaño del historial y tools disponibles |
| `llm_response` | Paso del bucle, modelo usado, duración, texto y tools que pidió (con argumentos); los reintentos/modelos de respaldo van en `attempts` |
| `tool_result` | Tool, parámetros, `ok`/`error`, duración y resultado (recortado a 4000 caracteres) |
| `chat_finished` | Respuesta final, nº de pasos, duración total y acciones pendientes creadas |
| `chat_failed` | Paso en que falló, error e intentos al LLM |

Cómo verlos:
- **Consola del backend:** una línea por paso (`AGENT_TRACE_LOG=0` la desactiva).
- **CLI:** `npm run trace -- [uid] [cantidad]` (sin uid, todos los usuarios).
- **API:** `GET /audit/traces?limit=10` devuelve las conversaciones con sus pasos. `POST /chat` devuelve el `traceId`.

Los mensajes y resultados pueden contener datos bancarios: define cuánto tiempo conservarlos antes de pasar a producción.

## Modelo de datos
- `users/{uid}/accounts/{id}`: cuentas monetaria y de ahorro (`status`: `active`/`blocked`; si falta, activa) y su subcolección `movements`.
- `users/{uid}/cards/{id}`: tarjetas. La de crédito (`productType: 20`) guarda saldo, límite, número y `movements`; la de débito se crea sola por cada cuenta monetaria. Solo el backend escribe aquí.
- Si tienes la tarjeta de crédito en `accounts` (versión anterior), `npm run migrate:cards` muestra el plan y `npm run migrate:cards -- --apply` la mueve a `cards` con un respaldo en `backups/`.

## Puesta en marcha
```bash
cd backend
npm install
cp .env.example .env      # completa GEMINI_API_KEY y credenciales
npm run seed -- <uid>      # opcional: cuentas, tarjetas y movimientos de prueba
npm run dev
```
- **Gemini API key** (capa gratuita): https://aistudio.google.com/apikey → `GEMINI_API_KEY`.
- **Firestore**: Firebase Console → Configuración del proyecto → Cuentas de servicio → *Generar nueva clave privada*. Guarda el JSON como `backend/service-account.json` (ignorado por git) y apunta `GOOGLE_APPLICATION_CREDENTIALS` a él.
- **Sin Firebase** (demo/pruebas): `STORE=memory DEV_AUTH=1 npm run dev` y usa `Authorization: Bearer dev:dev-user`.
- Publica las reglas: `firebase deploy --only firestore:rules`.
- Inspeccionar el servidor MCP: `MCP_UID=<uid> npx @modelcontextprotocol/inspector npm run mcp`.
- Android emulador → `http://10.0.2.2:3000`; iOS simulador → `http://localhost:3000`.

## API
Todas (excepto `/health`) requieren `Authorization: Bearer <Firebase ID token>`.

`POST /chat`
```json
{ "message": "Viajo a México del 2026-12-01 al 2026-12-06", "history": [{ "role": "user", "text": "hola" }] }
```
```json
{ "reply": "Preparé el aviso de viaje…", "pendingActions": [PendingAction] }
```

`PendingAction`
```json
{
  "id": "uuid",
  "kind": "travel_notice | deposit | service_payment | card_block",
  "summary": "Pagar Q150.00 a Tigo, contrato 123, desde Cuenta Monetaria (0101 2233 4455 6677)",
  "params": {},
  "status": "pending",
  "createdAt": "ISO-8601",
  "expiresAt": "ISO-8601"
}
```

- `GET /actions/pending` → `PendingAction[]` vigentes.
- `POST /actions/:id/approve` → `{ "status": "executed", "summary": "…", "result": {} }` (404 no existe, 409 ya procesada, 410 expirada, 400 validación).
- `POST /actions/:id/reject` → `{ "status": "rejected" }`.
- `GET /audit` → últimas 50 entradas.

## Pruebas
`npm test` (vitest, usa `MemoryStore` y un LLM simulado).
