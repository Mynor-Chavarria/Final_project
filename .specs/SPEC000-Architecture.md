# Especificación de la arquitectura

## 1. Introducción
Describe los componentes del asistente, qué hace cada uno, cómo se comunican y **dónde se usa IA**. La regla central: **solo el agente usa IA; el MCP no.**

## 2. Componentes

```
App Flutter ──HTTP + token de Firebase──▶ API Express        (backend/src/http/app.ts)
                                            │ POST /chat
                                            ▼
                                   AGENTE        (backend/src/agent)  ──▶ Gemini   ← único uso de IA
                                            │ function calling
                                            ▼ transporte en memoria
                                   SERVIDOR MCP  (backend/src/mcp)    ← sin IA
                                            │
                                            ▼
                                   DOMINIO       (backend/src/domain)
                                            │
                                            ▼
                                   ALMACÉN       (backend/src/store)  → Firestore | memoria
```

| Componente | Responsabilidad | ¿Usa IA? |
|---|---|---|
| `src/agent/gemini.ts` | Llama a Gemini (reintentos, modelos de respaldo, tiempo límite) | **Sí (única)** |
| `src/agent/agent.ts` | Bucle: modelo → herramienta → modelo. Prompt, idioma, historial, trazas | Orquesta al modelo |
| `src/mcp/server.ts` | Define y ejecuta las herramientas (lectura y preparación) | No |
| `src/domain/actions.ts` | Valida y ejecuta las acciones (preparar, aprobar, rechazar) | No |
| `src/store/*` | Persistencia (Firestore o memoria) | No |
| `src/http/app.ts` | Autenticación, `/chat`, `/actions/*`, `/audit*` | No |
| `src/i18n.ts` | Idiomas y textos que genera el backend | No |

## 3. Fronteras de dependencia
- Permitido: `agent → mcp → domain → store`, y `http → agent/domain/store`.
- Prohibido: que `mcp`, `domain` o `store` importen `agent` o `@google/genai`. Lo garantiza `backend/test/architecture.test.ts`.
- El agente se comunica con el modelo solo mediante la interfaz `LlmClient` (`src/agent/llm.ts`).

## 4. Flujo de una conversación (`POST /chat`)
1. La app envía `{ message, history, locale }` con el token de Firebase.
2. La API valida el token y obtiene el `uid`.
3. El agente crea un servidor MCP **para esa conversación** (con el `uid` y el idioma) y se conecta a él por memoria.
4. El agente le pasa al modelo el prompt, el historial y las herramientas que lista el MCP.
5. El modelo pide herramientas; el agente las ejecuta contra el MCP y le devuelve el resultado. Repite hasta 6 pasos.
6. Las herramientas de preparación dejan una acción **pendiente**; el agente la devuelve a la app junto con su respuesta de texto.
7. La app muestra la tarjeta de confirmación. Aprobar o rechazar ya no pasa por el modelo (SPEC003).

## 5. Configuración (`backend/.env`)
| Variable | Uso |
|---|---|
| `GEMINI_API_KEY` | Clave del modelo; sin ella `/chat` responde 503 |
| `GEMINI_MODEL` | Modelo principal (por defecto `gemini-2.5-flash`) |
| `STORE` | `firestore` o `memory` |
| `DEV_AUTH` | `1` acepta `Bearer dev:<uid>` (solo desarrollo) |
| `FIREBASE_PROJECT_ID`, `GOOGLE_APPLICATION_CREDENTIALS` | Acceso a Firestore |
