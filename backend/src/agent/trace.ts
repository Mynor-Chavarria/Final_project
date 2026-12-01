import { randomUUID } from 'node:crypto';
import type { Store } from '../store/store.js';
import type { AuditEntry, AuditEvent } from '../types.js';

const MAX_DETAIL_CHARS = 4000;

export const truncate = (value: unknown, max = MAX_DETAIL_CHARS) => {
  const text = typeof value === 'string' ? value : JSON.stringify(value);
  return text.length > max ? `${text.slice(0, max)}… (${text.length} caracteres)` : text;
};

type Fields = Partial<Pick<AuditEntry, 'tool' | 'params' | 'outcome' | 'step' | 'detail'>>;

/**
 * Registra cada paso de una conversación con el agente en el audit log.
 * Las escrituras se encadenan para conservar el orden sin frenar la respuesta;
 * un fallo al auditar nunca interrumpe el chat.
 */
export class Trace {
  readonly id = randomUUID();
  private seq = 0;
  private chain: Promise<unknown> = Promise.resolve();
  private readonly console = process.env.NODE_ENV !== 'test' && process.env.AGENT_TRACE_LOG !== '0';

  constructor(
    private store: Store,
    private uid: string,
  ) {}

  record(event: AuditEvent, fields: Fields = {}, consoleLine?: string) {
    const entry = { actor: 'agent' as const, event, traceId: this.id, seq: this.seq++, ...fields };
    this.chain = this.chain
      .then(() => this.store.appendAudit(this.uid, entry))
      .catch((error) => console.warn('No se pudo auditar el paso del agente:', error));
    if (this.console && consoleLine) console.log(`[trace ${this.id.slice(0, 8)}] ${consoleLine}`);
  }

  flush() {
    return this.chain;
  }
}

export interface TraceSummary {
  traceId: string;
  startedAt: string;
  status: 'ok' | 'failed' | 'incomplete';
  message?: string;
  reply?: string;
  durationMs?: number;
  steps: AuditEntry[];
}

const TRACE_EVENTS = new Set<AuditEvent>([
  'chat_started',
  'llm_response',
  'tool_result',
  'chat_finished',
  'chat_failed',
]);

/** Agrupa las entradas del audit log por conversación, con los pasos en orden. */
export function groupTraces(entries: AuditEntry[]): TraceSummary[] {
  const byTrace = new Map<string, AuditEntry[]>();
  for (const entry of entries) {
    if (!entry.traceId || !TRACE_EVENTS.has(entry.event)) continue;
    byTrace.set(entry.traceId, [...(byTrace.get(entry.traceId) ?? []), entry]);
  }

  return [...byTrace.entries()]
    .map(([traceId, items]) => {
      const steps = items.sort((a, b) => (a.seq ?? 0) - (b.seq ?? 0));
      const started = steps.find((s) => s.event === 'chat_started');
      const finished = steps.find((s) => s.event === 'chat_finished');
      const failed = steps.find((s) => s.event === 'chat_failed');
      return {
        traceId,
        startedAt: steps[0]!.at,
        status: failed ? 'failed' : finished ? 'ok' : 'incomplete',
        message: started?.detail?.message as string | undefined,
        reply: finished?.detail?.reply as string | undefined,
        durationMs: (finished ?? failed)?.detail?.totalMs as number | undefined,
        steps,
      } satisfies TraceSummary;
    })
    .sort((a, b) => b.startedAt.localeCompare(a.startedAt));
}
