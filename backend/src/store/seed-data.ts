import type { Account, Card, Movement } from '../types.js';
import { seedBanks } from './banks-data.js';
import type { MemoryStore } from './memory.js';
import { seedProviders } from './providers-data.js';

/** Cuentas que siembra la app Flutter (dashboard_local_datasource_impl.dart). */
export const seedProducts = [
  { id: '0101223344556677', productType: 3, accountName: 'accountMonetary', accountNumber: '3344556677', currency: 'GTQ', availableBalance: 8425.5, currentBalance: 8425.5 },
  { id: '0101998877665544', productType: 4, accountName: 'accountSaving', accountNumber: '8877665544', currency: 'GTQ', availableBalance: 15230, currentBalance: 15230 },
] as const;

/** La tarjeta de crédito vive en `cards` (con saldo, límite y movimientos), no en `accounts`. */
export const seedCreditCard = {
  id: 'card-4500123456789010',
  productType: 20,
  accountName: 'creditCard',
  accountNumber: '4500 1234 5678 9010',
  accountId: '4500123456789010',
  brand: 'Visa Crédito',
  last4: '9010',
  currency: 'USD',
  availableBalance: 1200,
  currentBalance: 300,
  creditLimit: 1500,
  status: 'active',
  internationalEnabled: false,
} as const;

export const seedDebitCard = {
  id: 'card-0101223344556677',
  accountId: '0101223344556677',
  brand: 'Visa Débito',
  last4: '6677',
  status: 'active',
  internationalEnabled: false,
} as const;

export const seedMovementRows = [
  ['Supermercado La Torre', 'debit', 312.4, 'comida'],
  ['Depósito de nómina', 'credit', 6500, 'ingresos'],
  ['Gasolinera Puma', 'debit', 250, 'transporte'],
  ['Pago EEGSA', 'debit', 389.75, 'servicios'],
  ['Restaurante Pollo Campero', 'debit', 96.5, 'comida'],
  ['Pago Tigo', 'debit', 149, 'servicios'],
  ['Farmacia Cruz Verde', 'debit', 178.3, 'salud'],
  ['Transferencia recibida', 'credit', 1000, 'transferencia'],
] as const;

export function seedMemory(store: MemoryStore, uid: string) {
  const accounts: Account[] = seedProducts.map((p) => ({
    id: p.id,
    name: { 3: 'Cuenta Monetaria', 4: 'Cuenta de Ahorro' }[p.productType],
    type: p.productType === 4 ? 'ahorro' : 'monetaria',
    number: p.accountNumber,
    holderName: 'Cliente Demo',
    balance: p.availableBalance,
    currency: p.currency,
    status: 'active',
  }));
  const cards: Card[] = [
    {
      id: seedCreditCard.id,
      accountId: seedCreditCard.accountId,
      brand: seedCreditCard.brand,
      last4: seedCreditCard.last4,
      status: 'active',
      internationalEnabled: false,
      number: seedCreditCard.accountNumber,
      balance: seedCreditCard.availableBalance,
      creditLimit: seedCreditCard.creditLimit,
      currency: seedCreditCard.currency,
    },
    { ...seedDebitCard },
  ];
  const movements: Movement[] = seedMovementRows.map(([description, type, amount, category], i) => ({
    id: `m-${i}`,
    type,
    amount,
    description,
    category,
    createdAt: new Date(Date.now() - i * 86_400_000).toISOString(),
    balanceAfter: 0,
  }));
  store.setBanks(seedBanks);
  store.setProviders(seedProviders);
  store.seed(uid, accounts, cards, {
    '0101223344556677': movements,
    '0101998877665544': movements,
    [seedCreditCard.id]: movements,
  });
}
