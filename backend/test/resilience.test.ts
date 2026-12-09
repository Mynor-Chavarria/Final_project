import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { runAgent } from '../src/agent/agent.js';
import { GeminiClient } from '../src/agent/gemini.js';
import { LlmUnavailableError, type LlmClient } from '../src/agent/llm.js';
import { groupTraces } from '../src/agent/trace.js';
import { createApp, devAuthenticator } from '../src/http/app.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

class ApiError extends Error {
  constructor(
    readonly status: number,
    message = 'error',
  ) {
    super(message);
  }
}

const text = (t: string) => ({ candidates: [{ content: { parts: [{ text: t }] } }] });
const input = { system: 's', messages: [], tools: [] };

/** Cliente falso: cada modelo responde con lo que diga `behaviour`, y se anota el orden de las llamadas. */
function fakeClient(behaviour: Record<string, 'ok' | number>) {
  const calls: string[] = [];
  return {
    calls,
    client: {
      models: {
        async generateContent(args: Record<string, unknown>) {
          const model = String(args.model);
          calls.push(model);
          const result = behaviour[model] ?? 503;
          if (result === 'ok') return text(`respuesta de ${model}`);
          throw new ApiError(result);
        },
      },
    },
  };
}

const gemini = (behaviour: Record<string, 'ok' | number>, fallbackModels = ['b', 'c']) => {
  const fake = fakeClient(behaviour);
  const sleeps: number[] = [];
  const llm = new GeminiClient('key', 'a', {
    client: fake.client,
    fallbackModels,
    sleep: async (ms) => void sleeps.push(ms),
  });
  return { llm, calls: fake.calls, sleeps };
};

describe('GeminiClient: resiliencia', () => {
  it('si el principal está saturado pasa de inmediato al siguiente modelo, sin reintentar el caído ni esperar', async () => {
    const { llm, calls, sleeps } = gemini({ a: 503, b: 'ok' });
    const attempts: string[] = [];

    const parts = await llm.generate({ ...input, onAttempt: (a) => attempts.push(`${a.model}:${a.ok}`) });

    expect(parts).toEqual([{ text: 'respuesta de b' }]);
    expect(calls).toEqual(['a', 'b']);
    expect(sleeps).toEqual([]);
    expect(attempts).toEqual(['a:false', 'b:true']);
  });

  it('también salta de modelo con 429 (cuota) y con errores sin estado (tiempo agotado)', async () => {
    const fake = fakeClient({ a: 429, c: 'ok' });
    const generate = fake.client.models.generateContent;
    fake.client.models.generateContent = async (args) => {
      if (args.model === 'b') throw new Error('timeout');
      return generate(args);
    };
    const llm = new GeminiClient('key', 'a', { client: fake.client, fallbackModels: ['b', 'c'], sleep: async () => {} });

    expect(await llm.generate(input)).toEqual([{ text: 'respuesta de c' }]);
  });

  it('si todos fallan hace una segunda ronda tras una pausa y luego avisa que no está disponible', async () => {
    const { llm, calls, sleeps } = gemini({ a: 503, b: 503, c: 429 });

    const error = await llm.generate(input).catch((e) => e);

    expect(error).toBeInstanceOf(LlmUnavailableError);
    expect(calls).toEqual(['a', 'b', 'c', 'a', 'b', 'c']);
    expect(sleeps).toEqual([1500]);
  });

  it('la segunda ronda puede salvar la petición', async () => {
    const fake = fakeClient({});
    let round = 0;
    fake.client.models.generateContent = async (args) => {
      if (++round <= 3) throw new ApiError(503);
      return text(`respuesta de ${String(args.model)}`);
    };
    const llm = new GeminiClient('key', 'a', { client: fake.client, fallbackModels: ['b', 'c'], sleep: async () => {} });

    expect(await llm.generate(input)).toEqual([{ text: 'respuesta de a' }]);
  });

  it('un error de la petición o de la clave (400, 401, 404) no se reintenta ni cambia de modelo', async () => {
    for (const status of [400, 401, 404]) {
      const { llm, calls } = gemini({ a: status, b: 'ok' });
      await expect(llm.generate(input)).rejects.toMatchObject({ status });
      expect(calls).toEqual(['a']);
    }
  });

  it('no repite el modelo principal en la lista de respaldos', async () => {
    const { llm, calls } = gemini({ a: 503, b: 'ok' }, ['a', 'b']);
    await llm.generate(input);
    expect(calls).toEqual(['a', 'b']);
  });

  it('respeta el presupuesto de tiempo: sin tiempo no inicia otra llamada', async () => {
    const fake = fakeClient({ a: 503, b: 503, c: 503 });
    const llm = new GeminiClient('key', 'a', {
      client: fake.client,
      fallbackModels: ['b', 'c'],
      totalBudgetMs: 0,
      sleep: async () => {},
    });
    await expect(llm.generate(input)).rejects.toBeInstanceOf(LlmUnavailableError);
    expect(fake.calls).toEqual([]);
  });
});

describe('agente y API cuando el modelo no está disponible', () => {
  const busyLlm: LlmClient = {
    async generate({ onAttempt }) {
      onAttempt?.({ model: 'a', ok: false, ms: 5, status: 503, error: 'saturado' });
      throw new LlmUnavailableError('no disponible');
    },
  };

  let store: MemoryStore;
  let server: Server;
  let base: string;

  beforeAll(async () => {
    store = new MemoryStore();
    seedMemory(store, 'u1');
    server = createApp({ store, llm: busyLlm, authenticate: devAuthenticator() }).listen(0);
    await new Promise((resolve) => server.once('listening', resolve));
    base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
  });
  afterAll(() => {
    server.close();
  });

  const chat = (locale: string) =>
    fetch(`${base}/chat`, {
      method: 'POST',
      headers: { authorization: 'Bearer dev:u1', 'content-type': 'application/json' },
      body: JSON.stringify({ message: 'hola', locale }),
    });

  it('responde 503 con un mensaje claro en el idioma del usuario (no un error interno)', async () => {
    const es = await chat('es');
    expect(es.status).toBe(503);
    expect(await es.json()).toEqual({ error: 'El asistente tiene mucha demanda en este momento. Inténtalo de nuevo en unos segundos.' });

    const en = await chat('en');
    expect(en.status).toBe(503);
    expect(await en.json()).toEqual({ error: 'The assistant is very busy right now. Please try again in a few seconds.' });
  });

  it('deja registrada la traza del fallo con los intentos al modelo', async () => {
    await expect(runAgent({ llm: busyLlm, store, uid: 'u1', message: 'x', locale: 'en' })).rejects.toMatchObject({ status: 503 });
    const [trace] = groupTraces(await store.listAudit('u1', 50));
    expect(trace!.status).toBe('failed');
    expect(trace!.steps.at(-1)!.detail?.attempts).toEqual([{ model: 'a', ok: false, ms: 5, status: 503, error: 'saturado' }]);
  });
});
