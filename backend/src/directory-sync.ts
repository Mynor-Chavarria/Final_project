import 'dotenv/config';
import { getFirestore } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';

// Uso: npm run directory:sync [-- --rebuild]
// Publica las cuentas de todos los usuarios para poder transferirles. `--rebuild` borra antes el directorio
// (son datos derivados): necesario tras renumerar cuentas para no dejar números viejos apuntando a alguien.
const store = createStore();
const db = getFirestore();
if (process.argv.includes('--rebuild')) {
  await db.recursiveDelete(db.collection('accountDirectory'));
  console.log('Directorio borrado');
}
for (const user of await db.collection('users').listDocuments()) {
  await store.syncDirectory(user.id);
  console.log(`Directorio actualizado para ${user.id}`);
}
process.exit(0);
