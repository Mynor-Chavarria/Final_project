import 'dotenv/config';
import { mkdirSync, writeFileSync } from 'node:fs';
import { getFirestore, Timestamp, type DocumentData } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';
import { debitCardDoc, debitCardId } from './store/cards.js';

/**
 * Mueve la tarjeta de crédito de `users/{uid}/accounts` (productType 20) a `users/{uid}/cards`,
 * junto con sus movimientos, y garantiza la tarjeta de débito de la cuenta monetaria.
 *
 * Uso: npm run migrate:cards            (solo muestra el plan)
 *      npm run migrate:cards -- --apply (guarda un respaldo JSON, copia y borra el original)
 */
const apply = process.argv.includes('--apply');

createStore();
const db = getFirestore();

const plain = (value: unknown): unknown => {
  if (value instanceof Timestamp) return { __timestamp: value.toMillis() };
  if (Array.isArray(value)) return value.map(plain);
  if (value && typeof value === 'object') {
    return Object.fromEntries(Object.entries(value).map(([k, v]) => [k, plain(v)]));
  }
  return value;
};

const backup: Record<string, unknown> = {};

for (const userRef of await db.collection('users').listDocuments()) {
  const accounts = await userRef.collection('accounts').get();
  const credit = accounts.docs.filter((d) => Number(d.data().productType) === 20);
  const checking = accounts.docs.filter((d) => Number(d.data().productType) === 3);

  for (const acc of credit) {
    const cardRef = userRef.collection('cards').doc(`card-${acc.id}`);
    const existing = await cardRef.get();
    const movements = await acc.ref.collection('movements').get();
    console.log(`${userRef.id}: ${acc.id} -> cards/${cardRef.id} (${movements.size} movimientos)${existing.exists ? ' [ya existe, se fusiona]' : ''}`);
    if (!apply) continue;

    backup[`${userRef.id}/${acc.id}`] = {
      account: plain(acc.data()),
      existingCard: existing.exists ? plain(existing.data()) : null,
      movements: movements.docs.map((m) => ({ id: m.id, ...(plain(m.data()) as object) })),
    };

    const data = acc.data();
    const doc: DocumentData = {
      ...data,
      accountId: acc.id,
      brand: 'Visa Crédito',
      last4: String(data.accountNumber ?? acc.id).replace(/\D/g, '').slice(-4),
      // Se conservan el estado y el uso internacional si ya se operó esta tarjeta.
      status: existing.data()?.status ?? data.status ?? 'active',
      internationalEnabled: existing.data()?.internationalEnabled ?? false,
      updatedAt: Timestamp.now(),
    };
    await cardRef.set(doc, { merge: true });
    for (const m of movements.docs) await cardRef.collection('movements').doc(m.id).set(m.data());

    const copied = (await cardRef.collection('movements').get()).size;
    if (copied < movements.size) throw new Error(`Copia incompleta de ${acc.id}: ${copied}/${movements.size}`);
  }

  for (const acc of checking) {
    const ref = userRef.collection('cards').doc(debitCardId(acc.id));
    if ((await ref.get()).exists) continue;
    console.log(`${userRef.id}: crear tarjeta de débito ${ref.id}`);
    if (apply) await ref.set(debitCardDoc(acc.id, acc.data().accountNumber));
  }
}

if (!apply) {
  console.log('\nSolo simulación. Ejecuta con --apply para migrar.');
  process.exit(0);
}

mkdirSync('backups', { recursive: true });
const file = `backups/cards-migration-${Date.now()}.json`;
writeFileSync(file, JSON.stringify(backup, null, 2), { mode: 0o600 });
console.log(`\nRespaldo guardado en ${file}`);

// Solo se borra el original cuando el respaldo y la copia ya existen.
for (const key of Object.keys(backup)) {
  const [uid, accountId] = key.split('/') as [string, string];
  await db.recursiveDelete(db.collection('users').doc(uid).collection('accounts').doc(accountId));
  console.log(`Eliminado users/${uid}/accounts/${accountId}`);
}
console.log('Migración terminada.');
process.exit(0);
