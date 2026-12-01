import type { Server } from 'node:http';
import type { AddressInfo } from 'node:net';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { createApp, devAuthenticator } from '../src/http/app.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

let server: Server;
let base: string;

beforeAll(async () => {
  const store = new MemoryStore();
  seedMemory(store, 'u1');
  server = createApp({ store, authenticate: devAuthenticator() }).listen(0);
  await new Promise((r) => server.once('listening', r));
  base = `http://127.0.0.1:${(server.address() as AddressInfo).port}`;
});
afterAll(() => {
  server.close();
});

const call = (path: string, init: RequestInit = {}, token = 'dev:u1') =>
  fetch(base + path, {
    ...init,
    headers: { authorization: `Bearer ${token}`, 'content-type': 'application/json' },
  });

describe('API HTTP', () => {
  it('health es público', async () => {
    expect((await fetch(`${base}/health`)).status).toBe(200);
  });

  it('exige autenticación', async () => {
    expect((await fetch(`${base}/audit`)).status).toBe(401);
    expect((await call('/audit', {}, 'basura')).status).toBe(401);
  });

  it('lista acciones pendientes vacías y responde 404 al aprobar una inexistente', async () => {
    expect(await (await call('/actions/pending')).json()).toEqual([]);
    expect((await call('/actions/nope/approve', { method: 'POST' })).status).toBe(404);
  });

  it('/chat responde 503 sin LLM configurado y 400 con cuerpo inválido', async () => {
    expect((await call('/chat', { method: 'POST', body: JSON.stringify({ message: 'hola' }) })).status).toBe(503);
    expect((await call('/chat', { method: 'POST', body: JSON.stringify({}) })).status).toBe(400);
  });
});
