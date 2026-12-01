import 'dotenv/config';
import { getFirestore } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';
import { seedProviders } from './store/providers-data.js';

// Uso: npm run seed:providers   (crea/actualiza el catálogo `serviceProviders`; no borra los que agregues a mano)
createStore();
const db = getFirestore();
const batch = db.batch();
for (const { id, ...provider } of seedProviders) batch.set(db.collection('serviceProviders').doc(id), provider, { merge: true });
await batch.commit();
console.log(`Catálogo de servicios publicado: ${seedProviders.map((p) => p.name).join(', ')}`);
process.exit(0);
