# Banca App (Flutter)

Aplicación móvil Flutter para flujo bancario (login, dashboard, transferencias, historial y ajustes).

## Requisitos

- Flutter SDK instalado
- Dart SDK `^3.7.2` (incluido con Flutter compatible)
- Xcode (iOS) y/o Android Studio + SDK (Android)

Verifica instalación:

```bash
flutter --version
flutter doctor
```

## Inicio rápido

1. Instala dependencias:

```bash
flutter pub get
```

2. Ejecuta la app:

```bash
flutter run
```

> También puedes ejecutar explícitamente el entrypoint de desarrollo:

```bash
flutter run -t lib/main_dev.dart
```

## Configuración de entorno

La app usa archivos JSON por entorno y carga valores desde `Env`.

- Desarrollo: `env_dev.json`
- Staging: `env_staging.json`
- Producción: `env_prod.json`

Ejemplo mínimo de `env_dev.json`:

```json
{
  "appName": "Banca App",
  "apiUrl": "https://api.ejemplo.com",
  "apiKey": "TU_API_KEY"
}
```

## Firebase Auth

La app usa `firebase_core` y `firebase_auth` para iniciar sesion con correo y
contrasena. Antes de ejecutar la app, habilita el proveedor
`Correo electronico/contrasena` en Firebase Console y genera la configuracion
del proyecto:

```bash
fvm dart pub global run flutterfire_cli:flutterfire configure --project=TU_PROJECT_ID --platforms=android,ios,web
```

Si el comando pide autenticacion, instala Firebase CLI, inicia sesion y vuelve a
ejecutarlo:

```bash
firebase login
```

El comando debe crear `lib/firebase_options.dart` y los archivos nativos de
Firebase para las plataformas seleccionadas.

## Estructura del proyecto

```text
lib/
	app/
		presentation/
	core/
		environmet/
	features/
		dashboard/
		history/
		login/
		settings/
		transfers/
	l10n/
	main.dart
	main_dev.dart
```

## Localización

El proyecto tiene soporte de idiomas con archivos ARB:

- `lib/l10n/app_es.arb`
- `lib/l10n/app_en.arb`

Si cambias traducciones, ejecuta:

```bash
flutter gen-l10n
```

## Comandos útiles

```bash
flutter analyze
flutter test
```

## Generación de código

El proyecto usa `freezed` y `json_serializable` para generar código boilerplate (modelos inmutables, `fromJson`/`toJson`, `copyWith`, etc.).

Los archivos generados tienen extensión `.freezed.dart` y `.g.dart`. **No los edites manualmente.**

### Generar una sola vez

```bash
dart run build_runner build --delete-conflicting-outputs
```

### Modo watch (regenera automáticamente al guardar)

```bash
dart run build_runner watch --delete-conflicting-outputs
```

### Solo generar localizaciones

```bash
flutter gen-l10n
```

> Ejecuta `build_runner` cada vez que agregues o modifiques una clase anotada con `@freezed` o `@JsonSerializable`.

## Git (opcional, si inicias repo local)

Si este proyecto aún no tiene repositorio Git:

```bash
git init
git config user.name "Tu Nombre"
git config user.email "tu-correo@ejemplo.com"
git add .
git commit -m "Initial commit"
```

## Asistente con agente + MCP

La pestaña **Asistente** conversa con un agente (Gemini) que usa un servidor **MCP** para consultar cuentas y *preparar* avisos de viaje, depósitos/transferencias y pagos de servicios. Cada operación se ejecuta solo tras la confirmación biométrica del usuario.

- Backend: [backend/README.md](backend/README.md) (`npm run dev`).
- Especificaciones del MCP y del agente (arquitectura, herramientas, seguridad, tareas): carpeta [.specs/](.specs/), empezando por [CONSTITUTION.md](.specs/CONSTITUTION.md) y [PLAN.md](.specs/PLAN.md).
- La URL del backend se define en `apiUrl` de `env_dev.json` (en el emulador de Android se usa `10.0.2.2` automáticamente).
- Publica las reglas con `firebase deploy --only firestore:rules` y siembra tarjetas con `npm run seed -- <uid>`.

## Transferencias
La pestaña **Transferencias** ofrece tres tipos: **Propias** (entre mis cuentas), **Terceros** (cuentas BAM de otras personas, validadas por número) y **Otros bancos ACH** (catálogo de bancos en Firestore). Terceros y ACH permiten guardar el destino como **favorito** con un checkbox. Cada transferencia pide biometría y se ejecuta en el backend de forma transaccional e idempotente.

- Requiere el backend encendido; ver la API en [backend/README.md](backend/README.md#transferencias).
- Primera vez: `npm run seed:banks` (catálogo de bancos), `npm run seed:providers` (servicios y operadores) y `npm run directory:sync` (directorio de cuentas) en `backend/`.

## Pagos y recargas
La pestaña **Pagos** permite **pagar servicios** (luz, agua, teléfono, internet) y hacer **recargas móviles**. Ambos guardan el servicio o teléfono como **favorito** con un checkbox, piden biometría y se ejecutan en el backend de forma transaccional e idempotente. El catálogo vive en la colección `serviceProviders` de Firestore.
- Arquitectura (por feature): `domain` (entidades, repositorio, casos de uso) → `data` (modelos, fuente remota, repositorio) → `presentation` (notifier, estado, vistas).
