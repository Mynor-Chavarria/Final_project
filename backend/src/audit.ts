import 'dotenv/config';
import { getFirestore } from 'firebase-admin/firestore';
import { createStore } from './store/index.js';
import type { AuditEntry } from './types.js';

/**
 * Historial legible de lo que se hizo con el asistente y las transferencias: acciones preparadas,
 * aprobadas, ejecutadas o rechazadas, y los avisos de viaje guardados.
 * Para ver paso a paso cada conversación con el agente usa `npm run trace`.
 *
 * Uso: npm run audit -- [uid] [--kind=travel_notice|deposit|service_payment|card_block|own|third_party|ach] [--limit=30]
 */
const args = process.argv.slice(2);
const uidArg = args.find((a) => !a.startsWith('--'));
const kind = args.find((a) => a.startsWith('--kind='))?.slice(7);
const limit = Number(args.find((a) => a.startsWith('--limit='))?.slice(8)) || 30;

const LABELS: Record<string, string> = {
  action_prepared: '📝 Preparada (esperaba tu aprobación)',
  action_approved: '👆 Aprobada con biometría',
  action_executed: '✅ Ejecutada',
  action_rejected: '🚫 Rechazada por ti',
  action_failed: '❌ Falló',
  transfer_executed: '💸 Transferencia ejecutada',
  transfer_failed: '❌ Transferencia rechazada',
  payment_executed: '💳 Pago ejecutado',
  payment_failed: '❌ Pago rechazado',
};

const KIND_NAMES: Record<string, string> = {
  travel_notice: 'Aviso de viaje',
  deposit: 'Depósito / transferencia',
  service_payment: 'Pago de servicio',
  recharge: 'Recarga móvil',
  card_block: 'Bloqueo de tarjeta',
  own: 'Transferencia propia',
  third_party: 'Transferencia a terceros',
  ach: 'Transferencia ACH',
};

const store = createStore();
const db = getFirestore();
const when = (iso: string) => new Date(iso).toLocaleString('es-GT', { hour12: false });
const date = (t: any) => (t?.toDate ? t.toDate().toLocaleString('es-GT', { hour12: false }) : '');

function describe(entry: AuditEntry, summaries: Map<string, string>) {
  const actionId = entry.params?.actionId as string | undefined;
  if (entry.event === 'transfer_executed' || entry.event === 'payment_executed') {
    return `${entry.params?.amount} de ${entry.params?.fromAccountId} → ${entry.params?.destination}`;
  }
  if (entry.event === 'transfer_failed' || entry.event === 'payment_failed') return `${entry.params?.amount}: ${entry.outcome}`;
  return entry.outcome || (actionId ? summaries.get(actionId) : '') || '';
}

const uids = uidArg ? [uidArg] : (await db.collection('users').listDocuments()).map((d) => d.id);

for (const uid of uids) {
  const entries = (await store.listAudit(uid, 500)).filter((e) => LABELS[e.event]);
  const summaries = new Map<string, string>();
  for (const e of entries) {
    const id = e.params?.actionId as string | undefined;
    if (id && e.outcome && !summaries.has(id)) summaries.set(id, e.outcome);
  }
  const shown = entries.filter((e) => !kind || e.tool === kind).slice(0, limit).reverse();
  const notices = await db.collection(`users/${uid}/travelNotices`).get();
  if (!shown.length && !notices.size) continue;

  console.log(`\n══════ usuario ${uid} ══════`);
  console.log(`Actividad${kind ? ` (${KIND_NAMES[kind] ?? kind})` : ''}, de la más antigua a la más reciente:\n`);
  for (const e of shown) {
    const name = KIND_NAMES[e.tool ?? ''] ?? e.tool ?? '';
    console.log(`${when(e.at)}  ${LABELS[e.event]}  [${name}]`);
    const detail = describe(e, summaries);
    if (detail) console.log(`    ${detail}`);
  }

  if (!kind || kind === 'travel_notice') {
    console.log(`\nAvisos de viaje guardados (${notices.size}):`);
    const sorted = notices.docs.sort((a, b) => b.data().createdAt.toMillis() - a.data().createdAt.toMillis());
    for (const n of sorted) {
      const d = n.data();
      console.log(`  • ${d.country}: ${d.from} → ${d.to}  (tarjeta ${d.cardId}, registrado ${date(d.createdAt)})`);
    }
  }
}
process.exit(0);
