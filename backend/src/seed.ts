import 'dotenv/config';
import { getFirestore, Timestamp } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';
import { seedCreditCard, seedDebitCard, seedMovementRows, seedProducts } from './store/seed-data.js';

// Uso: npm run seed -- <uid>   (siembra cuentas, tarjetas y movimientos de prueba)
const uid = process.argv[2];
if (!uid) {
  console.error('Uso: npm run seed -- <uid>');
  process.exit(1);
}
if (process.env.STORE === 'memory') {
  console.error('El seed requiere STORE=firestore.');
  process.exit(1);
}

createStore();
const db = getFirestore();
const user = db.collection('users').doc(uid);
const batch = db.batch();

for (const p of seedProducts) {
  batch.set(
    user.collection('accounts').doc(p.id),
    { ...p, id: p.id, accountHolderName: 'Cliente Demo', status: 'active', updatedAt: Timestamp.now() },
    { merge: true },
  );
}
const { id: creditId, ...creditDoc } = seedCreditCard;
const { id: debitId, ...debitDoc } = seedDebitCard;
batch.set(user.collection('cards').doc(creditId), { ...creditDoc, accountHolderName: 'Cliente Demo' }, { merge: true });
batch.set(user.collection('cards').doc(debitId), debitDoc, { merge: true });
seedMovementRows.forEach(([description, type, amount, category], i) => {
  batch.set(user.collection('cards').doc(creditId).collection('movements').doc(`seed-${i}`), {
    date: Timestamp.fromMillis(Date.now() - i * 86_400_000),
    description,
    type,
    amount,
    category,
  });
});

await batch.commit();
console.log(`Datos de prueba creados para ${uid}`);
