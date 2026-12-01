import { Client } from '@modelcontextprotocol/sdk/client/index.js';
import { InMemoryTransport } from '@modelcontextprotocol/sdk/inMemory.js';
import { beforeEach, describe, expect, it } from 'vitest';
import { buildSystemPrompt, runAgent } from '../src/agent/agent.js';
import type { LlmClient, LlmPart } from '../src/agent/llm.js';
import { groupTraces } from '../src/agent/trace.js';
import { ActionService } from '../src/domain/actions.js';
import { normalizeLocale } from '../src/i18n.js';
import { createBankingMcpServer } from '../src/mcp/server.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

const CHECKING = '0101223344556677';
const SAVINGS = '0101998877665544';
const nextWeek = (n: number) => new Date(Date.now() + n * 86_400_000).toISOString().slice(0, 10);

let store: MemoryStore;
beforeEach(() => {
  store = new MemoryStore();
  seedMemory(store, 'u1');
});

describe('idioma del agente', () => {
  it('normaliza el idioma de la app y usa español si no se soporta', () => {
    expect(normalizeLocale('en')).toBe('en');
    expect(normalizeLocale('EN-us')).toBe('en');
    expect(normalizeLocale('es_GT')).toBe('es');
    expect(normalizeLocale('fr')).toBe('es');
    expect(normalizeLocale(undefined)).toBe('es');
  });

  it('el prompt ordena responder en el idioma elegido, sin dejar marcadores', () => {
    const en = buildSystemPrompt('en', '2026-12-01');
    expect(en).toContain('inglés (English)');
    expect(en).not.toContain('{{');
    const es = buildSystemPrompt('es', '2026-12-01');
    expect(es).toContain('Respondes siempre en español');
    expect(es).not.toContain('inglés');
  });

  it('runAgent envía el idioma al modelo y lo deja en la auditoría', async () => {
    const systems: string[] = [];
    const llm: LlmClient = {
      async generate({ system }) {
        systems.push(system);
        return [{ text: 'Hello!' }];
      },
    };

    await runAgent({ llm, store, uid: 'u1', message: 'hola', locale: 'en' });
    await runAgent({ llm, store, uid: 'u1', message: 'hola' });

    expect(systems[0]).toContain('inglés (English)');
    expect(systems[1]).toContain('Respondes siempre en español');
    const traces = groupTraces(await store.listAudit('u1', 50));
    expect(traces.map((t) => t.steps[0]!.detail?.locale).sort()).toEqual(['en', 'es']);
  });

  it('los textos que genera el backend salen en el idioma pedido', async () => {
    const empty: LlmClient = { async generate() { return [] as LlmPart[]; } };
    expect((await runAgent({ llm: empty, store, uid: 'u1', message: 'x', locale: 'en' })).reply).toBe(
      'I could not generate a reply, please try again.',
    );
    expect((await runAgent({ llm: empty, store, uid: 'u1', message: 'x', locale: 'es' })).reply).toBe(
      'No pude generar una respuesta, intenta de nuevo.',
    );
  });

  it('los resúmenes de las acciones se generan en el idioma y se conservan al aprobar', async () => {
    const actions = new ActionService(store);
    const card = (await store.listCards('u1'))[0]!;

    const travelEn = await actions.prepare('u1', 'travel_notice', { cardId: card.id, country: 'Mexico', from: nextWeek(1), to: nextWeek(5) }, 'en');
    expect(travelEn.summary).toBe(`Travel notice to Mexico from ${nextWeek(1)} to ${nextWeek(5)} for the card ending in ${card.last4}`);

    const transferEn = await actions.prepare('u1', 'deposit', { fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 1500 }, 'en');
    expect(transferEn.summary).toBe('Transfer Q1,500.00 from Checking account (3344556677) to Savings account (8877665544)');

    const paymentEs = await actions.prepare('u1', 'service_payment', { fromAccountId: CHECKING, providerId: 'tigo', contractNumber: '123', amount: 100 }, 'es');
    expect(paymentEs.summary).toBe('Pagar Q100.00 a Tigo, contrato 123, desde Cuenta Monetaria (3344556677)');

    const block = await actions.prepare('u1', 'card_block', { cardId: card.id }, 'en');
    expect(block.summary).toBe(`Block the ${card.brand} card ending in ${card.last4}`);

    const approved = await actions.approve('u1', transferEn.id);
    expect(approved.summary).toBe(transferEn.summary);
    const executed = (await store.listAudit('u1', 20)).find((a) => a.event === 'action_executed')!;
    expect(executed.outcome).toBe(transferEn.summary);
  });

  it('get_accounts entrega los nombres de cuenta en el idioma del usuario', async () => {
    const names = async (locale: 'es' | 'en') => {
      const server = createBankingMcpServer({ store, uid: 'u1', locale });
      const client = new Client({ name: 't', version: '1' });
      const [c, s] = InMemoryTransport.createLinkedPair();
      await Promise.all([server.connect(s), client.connect(c)]);
      const result = await client.callTool({ name: 'get_accounts', arguments: {} });
      const text = (result.content as { text: string }[])[0]!.text;
      return (JSON.parse(text) as { name: string }[]).map((a) => a.name);
    };
    expect(await names('en')).toEqual(['Checking account', 'Savings account']);
    expect(await names('es')).toEqual(['Cuenta Monetaria', 'Cuenta de Ahorro']);
  });
});

describe('historial de la conversación', () => {
  it('no marca las respuestas pasadas y limpia la nota antigua que el modelo llegó a copiar', async () => {
    const seen: string[] = [];
    const llm: LlmClient = {
      async generate({ messages }) {
        seen.push(JSON.stringify(messages));
        return [{ text: '[Respuesta anterior; sus cifras pueden estar desactualizadas] Hola, ¿en qué te ayudo?' }];
      },
    };
    const result = await runAgent({
      llm,
      store,
      uid: 'u1',
      message: 'Hello',
      history: [
        { role: 'user', text: 'Hola' },
        { role: 'assistant', text: '[Respuesta anterior; sus cifras pueden estar desactualizadas, consulta de nuevo con las tools] Hola.' },
      ],
    });

    expect(seen[0]).not.toContain('Respuesta anterior');
    expect(seen[0]).toContain('"text":"Hola."');
    expect(result.reply).toBe('Hola, ¿en qué te ayudo?');
  });
});
