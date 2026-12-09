# Especificación de acciones y aprobación

## 1. Introducción
Define cómo una acción pasa de "preparada por el agente" a "ejecutada", y por qué el modelo nunca puede saltarse la aprobación del usuario.

## 2. Tipos de acción
| `kind` | Qué ejecuta al aprobar |
|---|---|
| `travel_notice` | Habilita el uso internacional de la tarjeta y guarda el aviso en `travelNotices` |
| `deposit` | Depósito a una cuenta, o transferencia entre cuentas propias (débito + crédito) |
| `service_payment` | Debita la cuenta origen (el pago al proveedor es simulado), categoría `servicios` |
| `card_block` | Cambia la tarjeta a `blocked` (no hay operación inversa en el asistente) |

## 3. Ciclo de vida

```
agente ── prepare_* ──▶ PENDIENTE ── POST /actions/:id/approve ──▶ EJECUTADA
                            │  ├─ POST /actions/:id/reject ──────▶ RECHAZADA
                            │  └─ pasan 5 minutos ───────────────▶ EXPIRADA
```
| Estado | Significado |
|---|---|
| `pending` | Preparada; espera al usuario |
| `executed` | Aprobada y ejecutada (guarda el resultado) |
| `rejected` | El usuario la rechazó |
| `expired` | Pasó el tiempo límite (TTL 5 min) |

## 4. Reglas
1. **Preparar** valida todo y guarda la acción con un resumen en el idioma del usuario. No modifica saldos ni estados.
2. **Aprobar** solo lo hace el usuario desde la app, con biometría, llamando al backend. El modelo no tiene forma de aprobar.
3. **Se valida de nuevo al aprobar** (saldo, estado de la cuenta o tarjeta): un cambio entre preparar y aprobar puede hacerla fallar.
4. **El resumen que vio el usuario se conserva** al ejecutar y en la auditoría.
5. **Límites:** monto máximo Q10,000 por operación; aviso de viaje no puede estar en el pasado; no se transfiere desde una tarjeta de crédito.
6. **Aislamiento:** otro usuario que intente aprobar o ver una acción recibe 404.

## 5. Idempotencia y concurrencia
- Aprobar una acción ya `executed` devuelve el resultado guardado sin repetir la operación.
- Una guarda en memoria evita dos aprobaciones simultáneas de la misma acción (409).
- Los movimientos de dinero se aplican en una transacción de Firestore (se revalida el saldo dentro de ella).

## 6. API
| Ruta | Respuesta |
|---|---|
| `GET /actions/pending` | Acciones pendientes y vigentes del usuario |
| `POST /actions/:id/approve` | `{ status: "executed", summary, result }` |
| `POST /actions/:id/reject` | `{ status: "rejected" }` |

Errores: `404` no existe, `409` ya procesada o en proceso, `410` expirada, `400` validación.

## 7. Objeto `PendingAction`
```json
{ "id": "uuid", "kind": "travel_notice | deposit | service_payment | card_block",
  "summary": "texto en el idioma del usuario", "params": {}, "status": "pending",
  "createdAt": "ISO-8601", "expiresAt": "ISO-8601" }
```

## 8. Pruebas
`test/backend.test.ts`: preparar no modifica saldos, aprobar ejecuta una sola vez, aviso de viaje, bloqueo de tarjeta, aislamiento entre usuarios, expiración, revalidación al aprobar. `test/i18n.test.ts`: resúmenes por idioma.
