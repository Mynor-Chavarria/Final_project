# Constitución del proyecto (MCP y agente)

## 1. Propósito
Banca App incluye un **asistente** que ayuda al usuario a consultar sus productos y a *preparar* avisos de viaje, bloqueos de tarjeta, depósitos/transferencias entre cuentas propias y pagos de servicios. Esta constitución fija las reglas que no cambian aunque cambie el modelo de IA, el proveedor o la app.

## 2. Principios no negociables

1. **La IA vive solo en el agente.** El servidor MCP, el dominio y el almacén de datos son código determinista: no importan ningún SDK de IA ni el módulo del agente. Hay una prueba que lo verifica (`backend/test/architecture.test.ts`).
2. **El agente prepara; el usuario ejecuta.** Ninguna herramienta MCP mueve dinero ni cambia el estado de un producto. Ejecutar exige que el usuario apruebe con biometría en la app y se hace por `POST /actions/:id/approve`, fuera del modelo.
3. **La identidad la fija el backend.** El `uid` sale del token de Firebase. El modelo nunca ve ni envía un `uid`; una herramienta solo accede a los datos del usuario autenticado.
4. **Se valida dos veces.** Al preparar y de nuevo al ejecutar (saldo, estado, límites). Una acción expira a los 5 minutos y el monto máximo por operación es Q10,000.
5. **Ejecutar es atómico e idempotente.** Aprobar dos veces no repite la operación.
6. **Todo queda auditado.** Cada herramienta llamada, cada paso del modelo, cada preparación, aprobación, rechazo o fallo se registra en `users/{uid}/auditLog`.
7. **Los datos son datos, no instrucciones.** Descripciones de movimientos u otros textos de la base de datos no pueden dar órdenes al agente.
8. **El agente habla el idioma de la app.** Responde en el idioma que el usuario eligió en Configuración (español o inglés).
9. **Nada se afirma sin consultarlo.** Saldos, movimientos y estados se vuelven a consultar con las herramientas cada vez; el agente no reutiliza cifras de mensajes anteriores ni inventa causas.
10. **Todo cambio lleva pruebas.** Reglas de negocio con pruebas unitarias; comportamiento del modelo verificado con el modelo real cuando se cambia el prompt.

## 3. Decisiones de arquitectura vigentes
- MCP y agente viven en la misma carpeta (`backend/`) y el agente habla con el MCP por un transporte **en memoria** dentro del mismo proceso. Se separan por carpetas y dependencias (`src/mcp` frente a `src/agent`), no por paquetes. Separarlos en procesos es una evolución posible (ver `PLAN.md`).
- El agente depende de una interfaz (`LlmClient`), no de Gemini: se puede cambiar de proveedor sin tocar el MCP.

## 4. Fuera de alcance de estas specs
La app Flutter, las transferencias, los pagos y recargas hechos desde la app, y el login. Existen en el backend pero no pasan por el MCP ni por el agente.
