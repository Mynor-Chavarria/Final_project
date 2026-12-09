import 'dotenv/config';
import { GeminiClient } from './agent/gemini.js';
import { createApp, devAuthenticator, firebaseAuthenticator } from './http/app.js';
import { createStore } from './store/index.js';

const memory = process.env.STORE === 'memory';
const devAuth = process.env.DEV_AUTH === '1';
const store = createStore();
const llm = process.env.GEMINI_API_KEY
  ? new GeminiClient(process.env.GEMINI_API_KEY, process.env.GEMINI_MODEL || undefined, {
      // Modelos de respaldo separados por comas; si no se define, se usa la lista por defecto.
      fallbackModels: process.env.GEMINI_FALLBACK_MODELS?.split(',')
        .map((m) => m.trim())
        .filter(Boolean),
    })
  : undefined;

// En memoria (solo desarrollo) cualquier token de la app se asigna al usuario sembrado 'dev-user'.
const authenticate = devAuth
  ? devAuthenticator(memory ? async () => 'dev-user' : firebaseAuthenticator)
  : firebaseAuthenticator;
const port = Number(process.env.PORT ?? 3000);

createApp({ store, llm, authenticate }).listen(port, () => {
  console.log(`Backend listo en http://localhost:${port} (store=${memory ? 'memory' : 'firestore'}, devAuth=${devAuth})`);
  if (!llm) console.warn('GEMINI_API_KEY no definido: /chat devolverá 503');
});
