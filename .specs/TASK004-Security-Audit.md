# Tareas: seguridad y auditoría (SPEC004)

## Hechas
- [x] Verificación del token de Firebase en todas las rutas (salvo `/health`).
- [x] `DEV_AUTH` solo para desarrollo.
- [x] Reglas de Firestore: el cliente solo lee `cards`, `travelNotices`, `pendingActions`, `auditLog`.
- [x] `auditLog` con acciones, herramientas y pasos del modelo.
- [x] Trazas por conversación (`chat_started` … `chat_finished`/`chat_failed`) con duración y resultado de cada herramienta.
- [x] `npm run audit` (línea de tiempo legible) y `npm run trace` (paso a paso).
- [x] `GET /audit` y `GET /audit/traces`.
- [x] Clave del modelo y de servicio fuera del repositorio (`.gitignore`).

## Pendientes (endurecimiento, fase 5)
- [ ] **Aprobación ligada al dispositivo** (passkey o firma): hoy el backend confía en que la app pidió la biometría.
- [ ] **Registro inmutable** o firmado para una auditoría formal.
- [ ] **Política de retención** de mensajes y resultados en las trazas (pueden contener datos bancarios).
- [ ] **Límite de uso** de `/chat` (el de `/transfers/lookup` ya existe: 20 por minuto).
- [ ] Revisar las reglas de Firestore: hoy el cliente puede escribir sus propias cuentas (incluido el saldo); debería hacerlo solo el backend.
- [ ] Pantalla de actividad en la app (historial de acciones y avisos de viaje).
