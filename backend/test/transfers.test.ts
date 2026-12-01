import { beforeEach, describe, expect, it } from 'vitest';
import { BankCatalog } from '../src/domain/banks.js';
import { TransferService } from '../src/domain/transfers.js';
import { MemoryStore } from '../src/store/memory.js';
import { seedMemory } from '../src/store/seed-data.js';

const CHECKING = '0101223344556677';
const SAVINGS = '0101998877665544';

let store: MemoryStore;
let service: TransferService;
let n = 0;
const id = () => `req-${String(++n).padStart(8, '0')}`;
const balance = async (uid: string, acc: string) => (await store.getAccount(uid, acc))!.balance;

beforeEach(() => {
  store = new MemoryStore();
  seedMemory(store, 'u1');
  seedMemory(store, 'u2');
  service = new TransferService(store, new BankCatalog(store));
});

describe('transferencias', () => {
  it('propias: debita y acredita con movimientos en ambas cuentas', async () => {
    const r = await service.execute('u1', { kind: 'own', requestId: id(), fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 100 });
    expect(r.fromBalance).toBe(8325.5);
    expect(await balance('u1', SAVINGS)).toBe(15330);
    expect((await store.listMovements('u1', CHECKING, 1))[0]).toMatchObject({ type: 'debit', amount: 100 });
    expect((await store.listMovements('u1', SAVINGS, 1))[0]).toMatchObject({ type: 'credit', amount: 100 });
  });

  it('terceros: acredita a otro usuario BAM y rechaza cuentas propias o inexistentes', async () => {
    await service.execute('u1', { kind: 'third_party', requestId: id(), fromAccountId: CHECKING, accountNumber: '3344 5566 77', amount: 50 })
      .then(() => { throw new Error('debió fallar'); }, (e) => expect(e.message).toContain('Es una de tus cuentas'));
    store.seed('u3', [{ id: 'X1', name: 'Cuenta de Ahorro', type: 'ahorro', number: '7000 1111 22', holderName: 'Ana López', balance: 10, currency: 'GTQ', status: 'active' }], []);

    expect(await service.lookup('u1', '7000-1111-22')).toMatchObject({ holderName: 'Ana López', accountType: 'ahorro' });
    await service.execute('u1', { kind: 'third_party', requestId: id(), fromAccountId: CHECKING, accountNumber: '7000111122', amount: 40, note: 'renta' });

    expect(await balance('u1', CHECKING)).toBe(8385.5);
    expect(await balance('u3', 'X1')).toBe(50);
    expect((await store.listMovements('u3', 'X1', 1))[0]!.description).toContain('Transferencia recibida');
    await expect(service.lookup('u1', '9999999999')).rejects.toMatchObject({ status: 404 });
    // Las cuentas BAM tienen exactamente 10 dígitos.
    await expect(service.lookup('u1', '700011112222')).rejects.toThrow('10 dígitos');
    await expect(service.lookup('u1', '700011112')).rejects.toThrow('10 dígitos');
  });

  it('ACH: solo debita, usa el catálogo y rechaza bancos desconocidos', async () => {
    const ach = { kind: 'ach' as const, fromAccountId: CHECKING, accountNumber: '123456789', holderName: 'Pedro Pérez', accountType: 'monetaria' as const, amount: 200 };
    const r = await service.execute('u1', { ...ach, requestId: id(), bankId: 'banrural' });
    expect(r.fromBalance).toBe(8225.5);
    expect((await store.listMovements('u1', CHECKING, 1))[0]!.description).toContain('ACH a Banrural');
    await expect(service.execute('u1', { ...ach, requestId: id(), bankId: 'no-existe' })).rejects.toThrow('Banco no disponible');
    expect(await balance('u1', CHECKING)).toBe(8225.5);
  });

  it('es idempotente por requestId: reintentar no duplica el débito', async () => {
    const req = { kind: 'own' as const, requestId: id(), fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 300 };
    await service.execute('u1', req);
    const again = await service.execute('u1', req);
    expect(again.duplicate).toBe(true);
    expect(await balance('u1', CHECKING)).toBe(8125.5);
  });

  it('el reintento devuelve el resultado original aunque el saldo ya no alcance, y rechaza el mismo id con otros datos', async () => {
    const req = { kind: 'own' as const, requestId: id(), fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 8000 };
    const first = await service.execute('u1', req);
    expect(await balance('u1', CHECKING)).toBe(425.5);

    const retry = await service.execute('u1', req);
    expect(retry).toMatchObject({ duplicate: true, transferId: first.transferId, fromBalance: 425.5 });
    expect(await balance('u1', CHECKING)).toBe(425.5);
    expect((await store.listAudit('u1', 20)).filter((a) => a.event === 'transfer_failed')).toHaveLength(0);

    await expect(service.execute('u1', { ...req, amount: 100 })).rejects.toMatchObject({ status: 409 });
  });

  it('valida saldo, monto, decimales y cuentas iguales sin mover dinero', async () => {
    const own = { kind: 'own' as const, fromAccountId: CHECKING, toAccountId: SAVINGS };
    await expect(service.execute('u1', { ...own, requestId: id(), amount: 9000 })).rejects.toThrow('Saldo insuficiente');
    await expect(service.execute('u1', { ...own, requestId: id(), amount: 10001 })).rejects.toThrow('monto máximo');
    await expect(service.execute('u1', { ...own, requestId: id(), amount: 1.005 })).rejects.toThrow('dos decimales');
    await expect(service.execute('u1', { ...own, requestId: id(), toAccountId: CHECKING, amount: 1 })).rejects.toThrow('distintas');
    expect(await balance('u1', CHECKING)).toBe(8425.5);
    const audit = await store.listAudit('u1', 10);
    expect(audit.filter((a) => a.event === 'transfer_failed')).toHaveLength(4);
  });
});

describe('favoritos', () => {
  it('se guardan solo si se pide, sin duplicar el mismo destino, y se pueden eliminar', async () => {
    const ach = { kind: 'ach' as const, fromAccountId: CHECKING, bankId: 'bi', accountNumber: '555 666 777', holderName: 'Luis Mora', accountType: 'ahorro' as const, amount: 10 };
    await service.execute('u1', { ...ach, requestId: id() });
    expect(await store.listFavorites('u1')).toHaveLength(0);

    const saved = await service.execute('u1', { ...ach, requestId: id(), saveFavorite: { alias: 'Luis' } });
    expect(saved.favoriteSaved).toBe(true);
    await service.execute('u1', { ...ach, requestId: id(), saveFavorite: { alias: 'Luis BI' } });
    const [fav, ...rest] = await store.listFavorites('u1');
    expect(rest).toHaveLength(0);
    expect(fav).toMatchObject({ kind: 'ach', alias: 'Luis BI', bankName: 'Banco Industrial', accountNumber: '555666777' });
    expect(await store.listFavorites('u2')).toHaveLength(0);

    expect(await store.deleteFavorite('u1', fav!.id)).toBe(true);
    expect(await store.deleteFavorite('u1', fav!.id)).toBe(false);
  });

  it('no se guardan favoritos para transferencias propias', async () => {
    const r = await service.execute('u1', { kind: 'own', requestId: id(), fromAccountId: CHECKING, toAccountId: SAVINGS, amount: 5, saveFavorite: { alias: 'x' } });
    expect(r.favoriteSaved).toBe(false);
    expect(await store.listFavorites('u1')).toHaveLength(0);
  });
});

describe('catálogo de bancos', () => {
  it('lista solo los bancos activos, en orden', async () => {
    const banks = await new BankCatalog(store).list();
    expect(banks.map((b) => b.id)).toEqual(['banrural', 'bi', 'gyt', 'bac', 'promerica']);
    store.setBanks([{ id: 'x', name: 'X', code: 'X', active: false, order: 1 }]);
    expect(await new BankCatalog(store).list()).toEqual([]);
  });
});

