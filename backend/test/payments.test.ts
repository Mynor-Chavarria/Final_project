import { beforeEach, describe, expect, it } from 'vitest';
import { PaymentService, normalizePhone } from '../src/domain/payments.js';
import { ProviderCatalog } from '../src/domain/provider-catalog.js';
import { ActionService } from '../src/domain/actions.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

const CHECKING = '0101223344556677';

let store: MemoryStore;
let service: PaymentService;
let n = 0;
const id = () => `pay-${String(++n).padStart(8, '0')}`;
const balance = async () => (await store.getAccount('u1', CHECKING))!.balance;

const service_ = { kind: 'service_payment' as const, fromAccountId: CHECKING, providerId: 'eegsa', reference: 'A-123456', amount: 389.75 };
const recharge = { kind: 'recharge' as const, fromAccountId: CHECKING, providerId: 'tigo', reference: '5551 2345', amount: 30 };

beforeEach(() => {
  store = new MemoryStore();
  seedMemory(store, 'u1');
  service = new PaymentService(store, new ProviderCatalog(store));
});

describe('pagos de servicios', () => {
  it('debita la cuenta, registra el movimiento y la auditoría sin guardar el contrato completo', async () => {
    const r = await service.execute('u1', { ...service_, requestId: id() });
    expect(r).toMatchObject({ kind: 'service_payment', amount: 389.75, duplicate: false, favoriteSaved: false });
    expect(await balance()).toBe(8035.75);

    const [mov] = await store.listMovements('u1', CHECKING, 1);
    expect(mov).toMatchObject({ type: 'debit', category: 'servicios' });
    expect(mov!.description).toBe('Pago EEGSA (Energía eléctrica) - contrato A-123456');

    const audit = (await store.listAudit('u1', 5)).find((a) => a.event === 'payment_executed')!;
    expect(JSON.stringify(audit.params)).toContain('****3456');
    expect(JSON.stringify(audit.params)).not.toContain('A-123456');
  });

  it('rechaza referencias inválidas, saldo insuficiente, servicios inexistentes y cuentas inactivas', async () => {
    await expect(service.execute('u1', { ...service_, requestId: id(), reference: 'a b' })).rejects.toThrow('inválido');
    await expect(service.execute('u1', { ...service_, requestId: id(), amount: 9000 })).rejects.toThrow('Saldo insuficiente');
    await expect(service.execute('u1', { ...service_, requestId: id(), providerId: 'nope' })).rejects.toMatchObject({ status: 404 });
    // Un operador solo de recargas no admite pago de servicios y viceversa.
    await expect(service.execute('u1', { ...service_, requestId: id(), providerId: 'telgua', kind: 'recharge', reference: '55512345', amount: 10 })).rejects.toMatchObject({ status: 404 });
    store.seed('u9', [{ id: 'z', name: 'Cuenta Monetaria', type: 'monetaria', number: '1111111111', holderName: 'Z', balance: 100, currency: 'GTQ', status: 'blocked' }], []);
    await expect(service.execute('u9', { ...service_, requestId: id(), fromAccountId: 'z', amount: 10 })).rejects.toThrow('no está activa');
    expect(await balance()).toBe(8425.5);
  });
});

describe('recargas móviles', () => {
  it('normaliza el teléfono (con o sin +502) y usa la categoría recargas', async () => {
    expect(normalizePhone('+502 5551-2345')).toBe('55512345');
    expect(normalizePhone('5551 2345')).toBe('55512345');

    const r = await service.execute('u1', { ...recharge, requestId: id() });
    expect(r.fromBalance).toBe(8395.5);
    const [mov] = await store.listMovements('u1', CHECKING, 1);
    expect(mov).toMatchObject({ category: 'recargas', amount: 30 });
    expect(mov!.description).toBe('Recarga Tigo - 55512345');
  });

  it('exige 8 dígitos y un monto entre Q5 y Q500', async () => {
    await expect(service.execute('u1', { ...recharge, requestId: id(), reference: '555123' })).rejects.toThrow('8 dígitos');
    await expect(service.execute('u1', { ...recharge, requestId: id(), amount: 4 })).rejects.toThrow('entre Q5.00 y Q500.00');
    await expect(service.execute('u1', { ...recharge, requestId: id(), amount: 501 })).rejects.toThrow('entre Q5.00 y Q500.00');
    expect(await balance()).toBe(8425.5);
  });
});

describe('idempotencia y favoritos', () => {
  it('el reintento devuelve el resultado original sin cobrar de nuevo, aunque ya no alcance el saldo', async () => {
    const req = { ...service_, requestId: id(), amount: 8425.5 };
    const first = await service.execute('u1', req);
    expect(await balance()).toBe(0);

    const retry = await service.execute('u1', req);
    expect(retry).toMatchObject({ duplicate: true, transferId: first.transferId });
    expect(await balance()).toBe(0);
    await expect(service.execute('u1', { ...req, amount: 1 })).rejects.toMatchObject({ status: 409 });
  });

  it('guarda favoritos solo si se pide, sin duplicar, separados por tipo y eliminables', async () => {
    await service.execute('u1', { ...recharge, requestId: id() });
    expect(await store.listPaymentFavorites('u1')).toHaveLength(0);

    const saved = await service.execute('u1', { ...recharge, requestId: id(), saveFavorite: { alias: 'Mi cel' } });
    expect(saved.favoriteSaved).toBe(true);
    await service.execute('u1', { ...recharge, requestId: id(), reference: '+502 5551 2345', saveFavorite: { alias: 'Celular' } });
    await service.execute('u1', { ...service_, requestId: id(), saveFavorite: { alias: 'Luz casa' } });

    const favorites = await store.listPaymentFavorites('u1');
    expect(favorites.map((f) => `${f.kind}:${f.alias}:${f.reference}`).sort()).toEqual([
      'recharge:Celular:55512345',
      'service_payment:Luz casa:A-123456',
    ]);
    expect(await store.listPaymentFavorites('u2')).toHaveLength(0);

    expect(await store.deletePaymentFavorite('u1', favorites[0]!.id)).toBe(true);
    expect(await store.deletePaymentFavorite('u1', favorites[0]!.id)).toBe(false);
  });
});

describe('catálogo de servicios', () => {
  it('filtra por tipo y solo muestra los activos; el asistente usa el mismo catálogo', async () => {
    const catalog = new ProviderCatalog(store);
    expect((await catalog.list('recharge')).map((p) => p.id)).toEqual(['tigo', 'claro']);
    expect((await catalog.list('service')).map((p) => p.id)).toEqual(['eegsa', 'empagua', 'tigo', 'claro', 'telgua', 'cable-color']);

    store.setProviders([{ id: 'x', name: 'X', category: 'otros', kinds: ['service'], active: false, order: 1 }]);
    expect(await new ProviderCatalog(store).list()).toEqual([]);

    // El asistente rechaza un servicio que no está activo en el catálogo.
    await expect(
      new ActionService(store).prepare('u1', 'service_payment', { fromAccountId: CHECKING, providerId: 'eegsa', contractNumber: '1', amount: 10 }),
    ).rejects.toMatchObject({ status: 404 });
  });
});
