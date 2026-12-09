# Tareas: arquitectura (SPEC000)

## Hechas
- [x] Separar por carpetas: `agent` → `mcp` → `domain` → `store`.
- [x] Aislar el modelo detrás de la interfaz `LlmClient` (`src/agent/llm.ts`).
- [x] Conectar agente y MCP por un transporte en memoria dentro del mismo proceso.
- [x] Servidor MCP creado por conversación, con `uid` e idioma del usuario.
- [x] Prueba de fronteras: `mcp`, `domain` y `store` no importan el agente ni SDK de IA; el SDK de Gemini solo aparece en `agent/gemini.ts` (`test/architecture.test.ts`).
- [x] Variables de entorno documentadas (`backend/.env.example`, `backend/README.md`).

## Pendientes
- [ ] Decidir si el MCP debe correr como servicio aparte (HTTP/SSE o proceso propio) cuando otro cliente lo necesite. Hoy solo hay transporte en memoria (agente) y stdio (inspector).
- [ ] Si se separa, mover `src/mcp`, `src/domain` y `src/store` a un paquete propio y dejar `src/agent` como cliente MCP.
