import 'dotenv/config';
import { getFirestore } from 'firebase-admin/firestore';
import { seedBanks } from './store/banks-data.js';
import { createStore } from './store/index.js';

// Uso: npm run seed:banks   (crea/actualiza el catálogo `banks`; no borra bancos que agregues a mano)
createStore();
const db = getFirestore();
const batch = db.batch();
for (const { id, ...bank } of seedBanks) batch.set(db.collection('banks').doc(id), bank, { merge: true });
await batch.commit();
console.log(`Catálogo de bancos publicado: ${seedBanks.map((b) => b.name).join(', ')}`);
process.exit(0);
