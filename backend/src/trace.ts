import 'dotenv/config';
import { getFirestore } from 'firebase-admin/firestore';
import { groupTraces } from './agent/trace.js';
import { createStore } from './store/index.js';

// Uso: npm run trace -- [uid] [cantidad]   (sin uid: todos los usuarios)
const [uidArg, countArg] = process.argv.slice(2);
const count = Number(countArg) || 3;

const store = createStore();
const uids = uidArg
  ? [uidArg]
  : (await getFirestore().collection('users').listDocuments()).map((d) => d.id);

const time = (iso: string) => new Date(iso).toLocaleTimeString('es-GT');
const json = (v: unknown) => (typeof v === 'string' ? v : JSON.stringify(v));

for (const uid of uids) {
  const traces = groupTraces(await store.listAudit(uid, 500)).slice(0, count);
  if (!traces.length) continue;
  console.log(`\n══════ usuario ${uid} ══════`);
  for (const t of traces) {
    console.log(`\n▶ ${t.startedAt} [${t.status}] ${t.durationMs ?? '?'}ms  trace=${t.traceId.slice(0, 8)}`);
    for (const s of t.steps) {
      const d = s.detail ?? {};
      const at = time(s.at);
      if (s.event === 'chat_started') console.log(`  ${at} 👤 usuario: ${d.message}`);
      else if (s.event === 'llm_response') {
        const calls = (d.toolCalls as { name: string; args: unknown }[]) ?? [];
        console.log(`  ${at} 🤖 paso ${s.step} · ${d.model} · ${d.ms}ms`);
        if (d.text) console.log(`       texto: ${d.text}`);
        for (const c of calls) console.log(`       → pide ${c.name}(${json(c.args)})`);
        if (d.attempts) console.log(`       intentos: ${json(d.attempts)}`);
      } else if (s.event === 'tool_result') {
        console.log(`  ${at} 🔧 ${s.tool} ${s.outcome} · ${d.ms}ms`);
        console.log(`       ← ${d.result}`);
      } else if (s.event === 'chat_finished') console.log(`  ${at} ✅ respuesta (${d.steps} pasos): ${d.reply}`);
      else if (s.event === 'chat_failed') console.log(`  ${at} ❌ falló en paso ${s.step}: ${s.outcome}`);
    }
  }
}
process.exit(0);
