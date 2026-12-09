# Especificación del servidor MCP

## 1. Introducción
El servidor MCP (`backend/src/mcp/server.ts`, nombre `banca-mcp`, versión `1.0.0`) expone al agente las operaciones bancarias como **herramientas**. Es código determinista: **no usa IA**. Decide el agente (el modelo); el MCP solo ejecuta lo que se le pide, con las reglas del dominio.

## 2. Principios
1. **Solo lectura y preparación.** Ninguna herramienta ejecuta una operación. No existen herramientas `execute*` ni `confirm*` (hay una prueba que lo exige).
2. **El `uid` es contexto, no parámetro.** Lo fija quien crea el servidor (`createBankingMcpServer({ uid })`). Ninguna herramienta recibe `uid`; aunque el modelo lo enviara en los argumentos, se ignora.
3. **Una instancia por conversación**, con el idioma del usuario.
4. **Errores de negocio como resultado, no como excepción:** un `DomainError` se devuelve como `isError: true` con su mensaje, para que el agente se lo explique al usuario.

## 3. Transportes
| Uso | Transporte | Archivo |
|---|---|---|
| Agente (producción y desarrollo) | En memoria, mismo proceso (`InMemoryTransport`) | `src/agent/agent.ts` |
| Inspección con cualquier cliente MCP | stdio | `src/mcp/stdio.ts` |

Para inspeccionarlo: `MCP_UID=<uid> npx @modelcontextprotocol/inspector npm run mcp`.

## 4. Contexto (`McpContext`)
| Campo | Descripción |
|---|---|
| `store` | Almacén de datos |
| `uid` | Usuario autenticado (lo fija el backend) |
| `onPrepared(action)` | Se llama por cada acción preparada, para devolverla a la app |
| `traced` | Si el agente ya audita cada paso (`tool_result`), no se duplica `tool_called` |
| `locale` | `es` o `en`: idioma de los resúmenes y de los nombres de cuenta |

## 5. Herramientas

### 5.1 Lectura (no modifican nada)
| Herramienta | Entrada | Salida |
|---|---|---|
| `get_accounts` | `type` (opcional: `monetaria` o `ahorro`) | `[{ id, name, type, number, balance, status }]`; `name` en el idioma del usuario |
| `get_movements` | `accountId`, `limit` (1–50, def. 10) | Movimientos de una cuenta; 404 si la cuenta no es del usuario |
| `list_cards` | `type` (opcional: `credit` o `debit`) | Tarjetas con `type`, `status` (`active`/`blocked`), `internationalEnabled`; las de crédito incluyen saldo y límite |
| `get_card_movements` | `cardId`, `limit` (1–50, def. 10) | Consumos de una tarjeta; 404 si no es del usuario |
| `list_service_providers` | — | `[{ id, name, category }]` de servicios activos (catálogo `serviceProviders`) |

### 5.2 Preparación (crean una acción pendiente; no la ejecutan)
| Herramienta | Entrada | Valida |
|---|---|---|
| `prepare_travel_notice` | `cardId`, `country` (≥2), `from`, `to` (`AAAA-MM-DD`) | Tarjeta existe y no está bloqueada, fechas válidas y no pasadas |
| `prepare_deposit` | `toAccountId`, `amount` (>0), `fromAccountId` (opcional) | Cuentas del usuario, activas, distintas; saldo; no desde crédito |
| `prepare_service_payment` | `fromAccountId`, `providerId`, `contractNumber`, `amount` (>0) | Proveedor activo, cuenta activa, saldo, no desde crédito |
| `prepare_card_block` | `cardId` | Tarjeta existe y no está ya bloqueada |

Todas validan además el monto máximo (Q10,000) y devuelven:
```json
{ "actionId": "uuid", "summary": "…en el idioma del usuario…", "status": "pending_user_approval",
  "note": "Aún NO se ejecutó. El usuario debe confirmar con biometría en la app." }
```

## 6. Qué NO puede hacer el MCP
Ejecutar movimientos, desbloquear tarjetas, cambiar el estado de una cuenta, crear o eliminar productos, ni acceder a datos de otro usuario.

## 7. Auditoría
Cada llamada queda registrada: como `tool_called` (si no hay agente) o como `tool_result` con duración y resultado (si lo orquesta el agente). Las preparaciones agregan `action_prepared`. Ver SPEC004.

## 8. Pruebas
`backend/test/backend.test.ts` (herramientas, ausencia de herramientas de ejecución, `uid` del contexto), `test/i18n.test.ts` (idioma) y `test/architecture.test.ts` (sin IA en el MCP).
