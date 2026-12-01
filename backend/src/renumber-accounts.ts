import 'dotenv/config';
import { randomInt } from 'node:crypto';
import { getFirestore } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';

/**
 * Las cuentas BAM tienen 10 dígitos y deben ser únicas. Este script revisa todas las cuentas y renumera las que
 * no cumplen (otra longitud o número repetido). Si el número actual es más largo, conserva sus últimos 10 dígitos
 * para que siga siendo reconocible; si eso choca con otra cuenta, genera uno nuevo. Las cuentas de `--keep`
 * (o del usuario más antiguo) se procesan primero y conservan su número. El id del documento no cambia:
 * movimientos y saldos quedan igual.
 *
 * Uso: npm run accounts:renumber [-- --keep=<uid>] [-- --apply]
 */
const apply = process.argv.includes('--apply');
const keepArg = process.argv.find((a) => a.startsWith('--keep='))?.slice(7);
const BAM_DIGITS = 10;

createStore();
const db = getFirestore();
const digits = (v: unknown) => String(v ?? '').replace(/\D/g, '');

const users = await db.collection('users').get();
const created = (d: FirebaseFirestore.QueryDocumentSnapshot) => d.data().createdAt?.toMillis?.() ?? 0;
const ordered = [...users.docs].sort((a, b) => (a.id === keepArg ? -1 : b.id === keepArg ? 1 : created(a) - created(b)));

const taken = new Set<string>();
for (const user of ordered) {
  const accounts = await user.ref.collection('accounts').get();
  for (const acc of accounts.docs) {
    const number = digits(acc.data().accountNumber ?? acc.id);
    if (number.length === BAM_DIGITS && !taken.has(number)) {
      taken.add(number);
      continue;
    }

    let next = number.length > BAM_DIGITS ? number.slice(-BAM_DIGITS) : '';
    while (next.length !== BAM_DIGITS || taken.has(next)) next = String(randomInt(0, 1e10)).padStart(BAM_DIGITS, '0');
    taken.add(next);
    console.log(`${user.id}: ${acc.data().accountName ?? acc.id} ${number} -> ${next}`);
    if (!apply) continue;

    await acc.ref.update({ accountNumber: next });
    // La tarjeta de débito toma los últimos 4 dígitos de su cuenta monetaria.
    const debit = user.ref.collection('cards').doc(`card-${acc.id}`);
    if (Number(acc.data().productType) === 3 && (await debit.get()).exists) await debit.update({ last4: next.slice(-4) });
  }
}
console.log(apply ? '\nListo. Ejecuta: npm run directory:sync' : '\nSolo simulación. Agrega --apply para renumerar.');
process.exit(0);
