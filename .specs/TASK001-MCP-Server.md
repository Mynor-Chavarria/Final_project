# Tareas: servidor MCP (SPEC001)

## Hechas
- [x] Herramientas de lectura: `get_accounts`, `get_movements`, `list_cards`, `get_card_movements`, `list_service_providers`.
- [x] Filtro por tipo en `get_accounts` (`monetaria`/`ahorro`) y `list_cards` (`credit`/`debit`); cada tarjeta indica su `type`.
- [x] Herramientas de preparación: `prepare_travel_notice`, `prepare_deposit`, `prepare_service_payment`, `prepare_card_block`.
- [x] Ninguna herramienta ejecuta (prueba: no existen `execute*` ni `confirm*`).
- [x] El `uid` viene del contexto; los argumentos del modelo no lo reemplazan (prueba).
- [x] Errores de negocio devueltos como `isError` para que el agente los explique.
- [x] Catálogo de servicios leído de Firestore (`serviceProviders`), compartido con la app.
- [x] Nombres de cuenta y resúmenes en el idioma del usuario.
- [x] Auditoría de cada llamada (`tool_called` o `tool_result`).
- [x] Servidor stdio para MCP Inspector (`npm run mcp`, con `MCP_UID`).

## Pendientes
- [ ] Herramientas de preparación para transferencias a terceros/ACH y recargas móviles (hoy solo se hacen desde la app).
- [ ] Herramienta de lectura del historial de avisos de viaje.
- [ ] Describir las herramientas en inglés cuando el idioma de la app sea inglés (hoy las descripciones están en español; el modelo las entiende).
