import type { DocumentData } from 'firebase-admin/firestore';
import type { Card } from '../types.js';

const digits = (v: unknown) => String(v ?? '').replace(/\D/g, '');

/** Mapea un documento de `users/{uid}/cards/{id}` al modelo de dominio. */
export function toCard(id: string, d: DocumentData): Card {
  const number = digits(d.accountNumber);
  return {
    id,
    accountId: String(d.accountId ?? id),
    brand: String(d.brand ?? 'Visa'),
    last4: String(d.last4 ?? number.slice(-4)),
    status: d.status === 'blocked' ? 'blocked' : 'active',
    internationalEnabled: d.internationalEnabled === true,
    ...(d.accountNumber !== undefined && { number: String(d.accountNumber) }),
    ...(d.availableBalance !== undefined && { balance: Number(d.availableBalance) }),
    ...(d.creditLimit != null && { creditLimit: Number(d.creditLimit) }),
    ...(d.currency !== undefined && { currency: String(d.currency) }),
  };
}

/** Tarjeta de débito vinculada a una cuenta monetaria (no tiene saldo propio). */
export function debitCardDoc(accountId: string, accountNumber: unknown): DocumentData {
  return {
    accountId,
    brand: 'Visa Débito',
    last4: digits(accountNumber).slice(-4),
    status: 'active',
    internationalEnabled: false,
  };
}

export const debitCardId = (accountId: string) => `card-${accountId}`;
