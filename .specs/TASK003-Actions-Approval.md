# Tareas: acciones y aprobación (SPEC003)

## Hechas
- [x] Acción pendiente con `id`, `kind`, `summary`, `params`, `status`, `expiresAt` (TTL 5 min).
- [x] Cuatro tipos: `travel_notice`, `deposit`, `service_payment`, `card_block`.
- [x] `GET /actions/pending`, `POST /actions/:id/approve`, `POST /actions/:id/reject`.
- [x] Doble validación (al preparar y al aprobar) y monto máximo Q10,000.
- [x] Aprobación idempotente y guarda contra aprobaciones simultáneas.
- [x] Movimientos de dinero en transacción de Firestore, revalidando el saldo dentro.
- [x] Aislamiento entre usuarios (404 para acciones ajenas).
- [x] Resumen en el idioma del usuario, conservado al ejecutar y en la auditoría.
- [x] App: tarjeta de confirmación con biometría (`local_auth`) antes de llamar a `approve`.

## Pendientes
- [ ] Mensajes de error del backend en el idioma de la app (hoy están en español).
- [ ] Aprobación ligada al dispositivo (ver TASK004).
- [ ] Limpiar acciones expiradas o antiguas (hoy quedan en `pendingActions`).
