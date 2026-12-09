import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { InMemoryTransport } from '@modelcontextprotocol/sdk/inMemory.js';
import { beforeEach, describe, expect, it } from 'vitest';
import { runAgent } from '../src/agent/agent.js';
import { groupTraces } from '../src/agent/trace.js';
import type { LlmClient, LlmPart } from '../src/agent/llm.js';
import { ActionService } from '../src/domain/actions.js';
import { createBankingMcpServer, PREPARE_TOOLS, READ_TOOLS } from '../src/mcp/server.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

const CHECKING = '0101223344556677';
const SAVINGS = '0101998877665544';
const nextWeek = (n: number) => new Date(Date.now() + n * 86_400_000).toISOString().slice(0, 10);

let store: MemoryStore;
let service: ActionService;

beforeEach(() => {
  store = new MemoryStore();
  seedMemory(store, 'u1');
  seedMemory(store, 'u2');
  service = new ActionService(store);
});

const balance = async (uid: string, id: string) => (await store.getAccount(uid, id))!.balance;

describe('acciones', () => {
  it('preparar no modifica saldos', async () => {
    const before = await balance('u1', CHECKING);
    await service.prepare('u1', 'service_payment', {
      fromAccountId: CHECKING, providerId: 'eegsa', contractNumber: '123', amount: 100,
    });
    expect(await balance('u1', CHECKING)).toBe(before);
  });

  it('aprobar ejecuta una sola vez (idempotente)', async () => {
    const before = await balance('u1', CHECKING);
    const action = await service.prepare('u1', 'deposit', {
      fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 500,
    });
    await service.approve('u1', action.id);
    await service.approve('u1', action.id);
    expect(await balance('u1', CHECKING)).toBe(before - 500);
    expect(await balance('u1', SAVINGS)).toBe(15730);
  });

  it('el aviso de viaje habilita el uso internacional', async () => {
    const card = (await store.listCards('u1'))[0]!;
    const action = await service.prepare('u1', 'travel_notice', {
      cardId: card.id, country: 'México', from: nextWeek(1), to: nextWeek(6),
    });
    await service.approve('u1', action.id);
    expect((await store.getCard('u1', card.id))!.internationalEnabled).toBe(true);
  });

  it('bloquear tarjeta solo ocurre al aprobar y luego rechaza nuevas operaciones', async () => {
    const card = (await store.listCards('u1'))[0]!;
    const action = await service.prepare('u1', 'card_block', { cardId: card.id });
    expect((await store.getCard('u1', card.id))!.status).toBe('active');
    await service.approve('u1', action.id);
    expect((await store.getCard('u1', card.id))!.status).toBe('blocked');
    await expect(service.prepare('u1', 'card_block', { cardId: card.id })).rejects.toThrow('ya está bloqueada');
    await expect(
      service.prepare('u1', 'travel_notice', { cardId: card.id, country: 'México', from: nextWeek(1), to: nextWeek(2) }),
    ).rejects.toThrow('bloqueada');
  });

  it('una cuenta no activa no admite operaciones', async () => {
    store.seed('u3', [{ ...(await store.getAccount('u1', CHECKING))!, status: 'blocked' }], []);
    await expect(
      service.prepare('u3', 'service_payment', { fromAccountId: CHECKING, providerId: 'tigo', contractNumber: '1', amount: 10 }),
    ).rejects.toThrow('no está activa');
  });

  it('otro usuario no puede aprobar ni ver la acción', async () => {
    const action = await service.prepare('u1', 'deposit', { toAccountId: SAVINGS, amount: 10 });
    await expect(service.approve('u2', action.id)).rejects.toMatchObject({ status: 404 });
    expect(await store.listPendingActions('u2')).toHaveLength(0);
  });

  it('rechaza acciones expiradas', async () => {
    const action = await service.prepare('u1', 'deposit', { toAccountId: SAVINGS, amount: 10 });
    await store.updatePendingAction('u1', action.id, { expiresAt: new Date(Date.now() - 1000).toISOString() });
    await expect(service.approve('u1', action.id)).rejects.toMatchObject({ status: 410 });
  });

  it('rechaza saldo insuficiente, montos sobre el límite y fechas pasadas', async () => {
    await expect(
      service.prepare('u1', 'service_payment', { fromAccountId: CHECKING, providerId: 'tigo', contractNumber: '1', amount: 9000 }),
    ).rejects.toThrow('Saldo insuficiente');
    await expect(
      service.prepare('u1', 'deposit', { toAccountId: SAVINGS, amount: 50_000 }),
    ).rejects.toThrow('máximo');
    const card = (await store.listCards('u1'))[0]!;
    await expect(
      service.prepare('u1', 'travel_notice', { cardId: card.id, country: 'México', from: '2020-01-01', to: '2020-01-05' }),
    ).rejects.toThrow('pasado');
  });

  it('revalida el saldo al aprobar', async () => {
    const action = await service.prepare('u1', 'service_payment', {
      fromAccountId: CHECKING, providerId: 'eegsa', contractNumber: '9', amount: 8000,
    });
    await store.applyTransfer('u1', { fromAccountId: CHECKING, amount: 5000, description: 'x', category: 'x' });
    await expect(service.approve('u1', action.id)).rejects.toThrow('Saldo insuficiente');
    expect(await balance('u1', CHECKING)).toBe(3425.5);
  });
});

describe('servidor MCP', () => {
  const callTool = async (name: string, args: Record<string, unknown> = {}) => {
    const server = createBankingMcpServer({ store, uid: 'u1' });
    const client = new Client({ name: 't', version: '1' });
    const [c, s] = InMemoryTransport.createLinkedPair();
    await Promise.all([server.connect(s), client.connect(c)]);
    const result = await client.callTool({ name, arguments: args });
    return JSON.parse((result.content as { text: string }[])[0]!.text) as { type: string; brand?: string; name?: string }[];
  };

  it('list_cards devuelve el tipo de cada tarjeta y filtra por crédito o débito', async () => {
    const all = await callTool('list_cards');
    expect(all.map((c) => `${c.brand}:${c.type}`).sort()).toEqual(['Visa Crédito:credit', 'Visa Débito:debit']);

    expect((await callTool('list_cards', { type: 'credit' })).map((c) => c.brand)).toEqual(['Visa Crédito']);
    expect((await callTool('list_cards', { type: 'debit' })).map((c) => c.brand)).toEqual(['Visa Débito']);
  });

  it('get_accounts filtra por tipo de cuenta', async () => {
    expect(await callTool('get_accounts')).toHaveLength(2);
    expect((await callTool('get_accounts', { type: 'ahorro' })).map((a) => a.type)).toEqual(['ahorro']);
    expect((await callTool('get_accounts', { type: 'monetaria' })).map((a) => a.type)).toEqual(['monetaria']);
  });

  it('expone lectura y preparación, y ninguna tool de ejecución', async () => {
    const server = createBankingMcpServer({ store, uid: 'u1' });
    const client = new Client({ name: 't', version: '1' });
    const [c, s] = InMemoryTransport.createLinkedPair();
    await Promise.all([server.connect(s), client.connect(c)]);
    const names = (await client.listTools()).tools.map((t) => t.name).sort();
    expect(names).toEqual([...READ_TOOLS, ...PREPARE_TOOLS].sort());
    expect(names.some((n) => n.startsWith('execute') || n.startsWith('confirm'))).toBe(false);
  });
});

describe('agente', () => {
  it('ejecuta el bucle de tool calls y devuelve las acciones preparadas', async () => {
    const script: LlmPart[][] = [
      [{ functionCall: { name: 'get_accounts', args: {} } }],
      [{ functionCall: { name: 'prepare_deposit', args: { toAccountId: SAVINGS, fromAccountId: CHECKING, amount: 200 } } }],
      [{ text: 'Preparé la transferencia, confírmala con tu huella.' }],
    ];
    const seen: unknown[] = [];
    const llm: LlmClient = {
      async generate({ messages }) {
        seen.push(messages.at(-1));
        return script.shift()!;
      },
    };
    const result = await runAgent({ llm, store, uid: 'u1', message: 'pasa Q200 a ahorro' });
    expect(result.reply).toContain('Preparé');
    expect(result.pendingActions).toHaveLength(1);
    expect(result.pendingActions[0]!.kind).toBe('deposit');
    expect(await balance('u1', CHECKING)).toBe(8425.5);
    expect(JSON.stringify(seen[1])).toContain('functionResponse');
  });

  it('la tool recibe el uid del contexto, no el del LLM', async () => {
    const llm: LlmClient = {
      calls: 0,
      async generate() {
        return this.calls++ === 0
          ? [{ functionCall: { name: 'get_accounts', args: { uid: 'u2' } } }]
          : [{ text: 'ok' }];
      },
    } as LlmClient & { calls: number };
    await runAgent({ llm, store, uid: 'u1', message: 'saldo' });
    const audit = await store.listAudit('u1', 10);
    expect(audit.some((a) => a.tool === 'get_accounts')).toBe(true);
    expect(await store.listAudit('u2', 10)).toHaveLength(0);
  });

  it('audita cada paso: mensaje, respuestas del LLM, resultado de cada tool y respuesta final', async () => {
    const script: LlmPart[][] = [
      [{ functionCall: { name: 'get_accounts', args: {} } }],
      [{ functionCall: { name: 'prepare_deposit', args: { toAccountId: SAVINGS, amount: 99999 } } }],
      [{ text: 'No puedo, supera el límite.' }],
    ];
    const llm: LlmClient = {
      async generate({ onAttempt }) {
        onAttempt?.({ model: 'fake-model', ok: true, ms: 1 });
        return script.shift()!;
      },
    };
    const result = await runAgent({ llm, store, uid: 'u1', message: 'deposita mucho' });

    const [trace] = groupTraces(await store.listAudit('u1', 100));
    expect(trace!.traceId).toBe(result.traceId);
    expect(trace!.status).toBe('ok');
    expect(trace!.message).toBe('deposita mucho');
    expect(trace!.steps.map((s) => s.event)).toEqual([
      'chat_started',
      'llm_response',
      'tool_result',
      'llm_response',
      'tool_result',
      'llm_response',
      'chat_finished',
    ]);
    const rejected = trace!.steps.filter((s) => s.event === 'tool_result')[1]!;
    expect(rejected.tool).toBe('prepare_deposit');
    expect(rejected.outcome).toBe('error');
    expect(String(rejected.detail?.result)).toContain('monto máximo');
    expect(trace!.steps[1]!.detail?.model).toBe('fake-model');
  });

  it('audita el fallo del LLM con el paso y los intentos', async () => {
    const llm: LlmClient = {
      async generate({ onAttempt }) {
        onAttempt?.({ model: 'fake-model', ok: false, ms: 5, status: 503, error: 'saturado' });
        throw new Error('saturado');
      },
    };
    await expect(runAgent({ llm, store, uid: 'u1', message: 'hola' })).rejects.toThrow('saturado');
    const [trace] = groupTraces(await store.listAudit('u1', 100));
    expect(trace!.status).toBe('failed');
    const failed = trace!.steps.at(-1)!;
    expect(failed.event).toBe('chat_failed');
    expect(failed.step).toBe(0);
    expect(failed.detail?.attempts).toEqual([
      { model: 'fake-model', ok: false, ms: 5, status: 503, error: 'saturado' },
    ]);
  });
});
