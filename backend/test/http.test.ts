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

  it('/banks lista el catálogo y /transfers ejecuta, valida y elimina favoritos', async () => {
    const banks = (await (await call('/banks')).json()) as { id: string }[];
    expect(banks.map((b) => b.id)).toContain('banrural');

    const body = {
      kind: 'ach', requestId: 'http-test-0001', fromAccountId: '0101223344556677', bankId: 'gyt',
      accountNumber: '987654321', holderName: 'Marta Díaz', accountType: 'monetaria', amount: 25,
      saveFavorite: { alias: 'Marta' },
    };
    const ok = await call('/transfers', { method: 'POST', body: JSON.stringify(body) });
    expect(ok.status).toBe(200);
    expect(await ok.json()).toMatchObject({ amount: 25, favoriteSaved: true, duplicate: false });

    const [fav] = (await (await call('/favorites')).json()) as { id: string; alias: string }[];
    expect(fav!.alias).toBe('Marta');
    expect((await call(`/favorites/${fav!.id}`, { method: 'DELETE' })).status).toBe(200);
    expect((await call(`/favorites/${fav!.id}`, { method: 'DELETE' })).status).toBe(404);

    const bad = await call('/transfers', { method: 'POST', body: JSON.stringify({ ...body, requestId: 'x', amount: -1 }) });
    expect(bad.status).toBe(400);
    const noFunds = await call('/transfers', { method: 'POST', body: JSON.stringify({ ...body, requestId: 'http-test-0002', amount: 9999 }) });
    expect(noFunds.status).toBe(400);
    expect(await call('/transfers/lookup?accountNumber=123').then((r) => r.status)).toBe(400);
  });

  it('/payments lista proveedores por tipo, paga, guarda favorito y valida', async () => {
    const recharge = (await (await call('/payments/providers?kind=recharge')).json()) as { id: string }[];
    expect(recharge.map((p) => p.id)).toEqual(['tigo', 'claro']);
    expect((await call('/payments/providers?kind=otro')).status).toBe(400);

    const body = {
      requestId: 'http-pay-0001', kind: 'recharge', fromAccountId: '0101223344556677', providerId: 'claro',
      reference: '5551-2345', amount: 20, saveFavorite: { alias: 'Mi cel' },
    };
    const ok = await call('/payments', { method: 'POST', body: JSON.stringify(body) });
    expect(ok.status).toBe(200);
    expect(await ok.json()).toMatchObject({ kind: 'recharge', amount: 20, favoriteSaved: true });

    const [fav] = (await (await call('/payments/favorites?kind=recharge')).json()) as { id: string; reference: string }[];
    expect(fav!.reference).toBe('55512345');
    expect(await (await call('/payments/favorites?kind=service_payment')).json()).toEqual([]);
    expect((await call(`/payments/favorites/${fav!.id}`, { method: 'DELETE' })).status).toBe(200);
    expect((await call(`/payments/favorites/${fav!.id}`, { method: 'DELETE' })).status).toBe(404);

    const short = await call('/payments', { method: 'POST', body: JSON.stringify({ ...body, requestId: 'http-pay-0002', reference: '123456' }) });
    expect(short.status).toBe(400);
  });
});
