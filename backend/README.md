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
- **Historial de acciones:** `npm run audit -- [uid] [--kind=travel_notice] [--limit=30]` muestra en español qué se preparó, aprobó, ejecutó o rechazó (avisos de viaje, depósitos, pagos, bloqueos y transferencias) y lista los avisos de viaje guardados. `--kind` acepta `travel_notice`, `deposit`, `service_payment`, `card_block`, `own`, `third_party` y `ach`.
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
- **Gemini API key** (capa gratuita): https://aistudio.google.com/apikey → `GEMINI_API_KEY`. Modelo principal en `GEMINI_MODEL`; si está saturado (503) o sin cuota (429), el agente pasa solo a los de `GEMINI_FALLBACK_MODELS` (opcional, separados por comas; hay una lista por defecto). Los modelos disponibles cambian con el tiempo: revisa los que responden a tu clave y ajusta esa lista si hace falta.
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

### Transferencias
La app mueve dinero solo por aquí (el cliente nunca escribe saldos). Los montos son en la moneda de la cuenta origen, con máximo Q10,000 por operación y dos decimales.

- `GET /banks` → catálogo de bancos ACH activos `[{ id, name, code }]` (colección `banks`, se cachea 5 min).
- `GET /transfers/lookup?accountNumber=…` → valida una cuenta BAM de un tercero `{ accountNumber, holderName, accountType, currency }`. Las cuentas BAM tienen **exactamente 10 dígitos** (se ignoran espacios y guiones); las de otros bancos (ACH) aceptan de 6 a 20. Errores: 400 longitud inválida o cuenta propia, 404 no existe, 429 más de 20 consultas por minuto.
- `POST /transfers` → ejecuta una transferencia en una sola transacción:
```json
{
  "requestId": "id único generado por la app (8–64 caracteres)",
  "kind": "own | third_party | ach",
  "fromAccountId": "0101223344556677",
  "amount": 125.5,
  "note": "opcional",
  "toAccountId": "solo own",
  "accountNumber": "solo third_party y ach",
  "bankId": "solo ach", "holderName": "solo ach", "accountType": "monetaria | ahorro (solo ach)",
  "saveFavorite": { "alias": "Mi proveedor" }
}
```
→ `{ transferId, kind, amount, currency, fromAccountId, fromBalance, createdAt, duplicate, favoriteSaved }`.
  - **Propias:** debita y acredita entre cuentas del usuario. **Terceros:** acredita la cuenta de otro usuario BAM. **ACH:** solo debita (la entrega al otro banco es simulada).
  - **Idempotente por `requestId`:** reenviar la misma solicitud devuelve el resultado original (`duplicate: true`) sin mover dinero, aunque el saldo ya no alcance; el mismo `requestId` con otros datos responde 409.
  - `saveFavorite` (solo terceros y ACH) guarda el destino en `users/{uid}/favorites`; guardar dos veces el mismo destino no lo duplica.
- `GET /favorites` → favoritos del usuario. `DELETE /favorites/:id` → elimina uno.

Datos: catálogo `banks/{id}`, favoritos `users/{uid}/favorites/{id}`, registro de transferencias `users/{uid}/transfers/{requestId}` y directorio `accountDirectory/{número}` → `{ uid, accountId }` para ubicar cuentas de terceros (el primero que reclama un número se lo queda; se actualiza solo y con `npm run directory:sync`).

### Pagos de servicios y recargas
Se ejecutan con la misma garantía que las transferencias (transacción, idempotencia por `requestId`, auditoría). El pago al proveedor es simulado: solo se debita la cuenta del usuario.

- `GET /payments/providers?kind=service_payment|recharge` → servicios u operadores activos `[{ id, name, category }]` (colección `serviceProviders`; Tigo y Claro admiten ambos tipos).
- `POST /payments` →
```json
{
  "requestId": "id único generado por la app (8–64 caracteres)",
  "kind": "service_payment | recharge",
  "fromAccountId": "0101223344556677",
  "providerId": "eegsa",
  "reference": "número de contrato/contador, o teléfono de 8 dígitos (acepta +502, espacios y guiones)",
  "amount": 250.5,
  "saveFavorite": { "alias": "Luz casa" }
}
```
→ `{ transferId, kind, amount, currency, fromAccountId, fromBalance, createdAt, duplicate, favoriteSaved }`.
  - **Servicios:** contrato de 3 a 30 caracteres (letras, números o guiones); cualquier monto positivo hasta Q10,000.
  - **Recargas:** teléfono de 8 dígitos y monto entre Q5 y Q500. El movimiento queda con categoría `recargas` (`servicios` para pagos).
  - La auditoría guarda solo los últimos 4 caracteres de la referencia.
- `GET /payments/favorites?kind=…` → favoritos de pago; `DELETE /payments/favorites/:id` → elimina uno (`users/{uid}/paymentFavorites`, separados de los favoritos de transferencias).

El asistente usa el mismo catálogo `serviceProviders` para sus pagos de servicios.

Scripts: `npm run seed:banks` publica el catálogo de bancos; `npm run seed:providers` publica el de servicios y operadores; `npm run accounts:renumber` (simulación; `-- --apply` para aplicar) lleva las cuentas a 10 dígitos únicos; `npm run directory:sync` actualiza el directorio (`-- --rebuild` lo borra y lo reconstruye, necesario tras renumerar).

## Pruebas
`npm test` (vitest, usa `MemoryStore` y un LLM simulado).
