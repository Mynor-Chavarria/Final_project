import { randomUUID } from 'node:crypto';
import {
  DomainError,
  type Account,
  type AuditEntry,
  type Card,
  type Movement,
  type PendingAction,
} from '../types.js';
import type { Store, TransferInput, TravelNotice } from './store.js';

interface UserData {
  accounts: Map<string, Account>;
  movements: Map<string, Movement[]>;
  cards: Map<string, Card>;
  actions: Map<string, PendingAction>;
  audit: AuditEntry[];
  notices: TravelNotice[];
}

export const round = (n: number) => Math.round(n * 100) / 100;

export class MemoryStore implements Store {
  private users = new Map<string, UserData>();

  private user(uid: string): UserData {
    let data = this.users.get(uid);
    if (!data) {
      data = {
        accounts: new Map(),
        movements: new Map(),
        cards: new Map(),
        actions: new Map(),
        audit: [],
        notices: [],
      };
      this.users.set(uid, data);
    }
    return data;
  }

  seed(uid: string, accounts: Account[], cards: Card[], movements: Record<string, Movement[]> = {}) {
    const data = this.user(uid);
    accounts.forEach((a) => data.accounts.set(a.id, { ...a }));
    cards.forEach((c) => data.cards.set(c.id, { ...c }));
    Object.entries(movements).forEach(([id, list]) => data.movements.set(id, [...list]));
  }

  async listAccounts(uid: string) {
    return [...this.user(uid).accounts.values()].map((a) => ({ ...a }));
  }
  async getAccount(uid: string, id: string) {
    const a = this.user(uid).accounts.get(id);
    return a ? { ...a } : null;
  }
  async listMovements(uid: string, accountId: string, limit: number) {
    return (this.user(uid).movements.get(accountId) ?? []).slice(0, limit);
  }
  async listCards(uid: string) {
    return [...this.user(uid).cards.values()].map((c) => ({ ...c }));
  }
  async listCardMovements(uid: string, cardId: string, limit: number) {
    return (this.user(uid).movements.get(cardId) ?? []).slice(0, limit);
  }
  async getCard(uid: string, id: string) {
    const c = this.user(uid).cards.get(id);
    return c ? { ...c } : null;
  }

  async savePendingAction(uid: string, action: PendingAction) {
    this.user(uid).actions.set(action.id, { ...action });
  }
  async getPendingAction(uid: string, id: string) {
    const a = this.user(uid).actions.get(id);
    return a ? { ...a } : null;
  }
  async listPendingActions(uid: string) {
    return [...this.user(uid).actions.values()]
      .filter((a) => a.status === 'pending')
      .map((a) => ({ ...a }));
  }
  async updatePendingAction(uid: string, id: string, patch: Partial<PendingAction>) {
    const current = this.user(uid).actions.get(id);
    if (current) this.user(uid).actions.set(id, { ...current, ...patch });
  }

  async applyTransfer(uid: string, input: TransferInput) {
    const data = this.user(uid);
    const from = input.fromAccountId ? data.accounts.get(input.fromAccountId) : undefined;
    const to = input.toAccountId ? data.accounts.get(input.toAccountId) : undefined;
    if (input.fromAccountId && !from) throw new DomainError('Cuenta origen no encontrada', 404);
    if (input.toAccountId && !to) throw new DomainError('Cuenta destino no encontrada', 404);
    if (from && from.balance < input.amount) throw new DomainError('Saldo insuficiente');
    if ((from && from.status !== 'active') || (to && to.status !== 'active')) throw new DomainError('La cuenta no está activa');

    const balances: Record<string, number> = {};
    const now = new Date().toISOString();
    const record = (acc: Account, type: 'debit' | 'credit') => {
      acc.balance = round(acc.balance + (type === 'credit' ? input.amount : -input.amount));
      balances[acc.id] = acc.balance;
      const list = data.movements.get(acc.id) ?? [];
      list.unshift({
        id: randomUUID(),
        type,
        amount: input.amount,
        description: input.description,
        category: input.category,
        createdAt: now,
        balanceAfter: acc.balance,
      });
      data.movements.set(acc.id, list);
    };
    if (from) record(from, 'debit');
    if (to) record(to, 'credit');
    return { balances };
  }

  async applyTravelNotice(uid: string, notice: TravelNotice) {
    const data = this.user(uid);
    const card = data.cards.get(notice.cardId);
    if (!card) throw new DomainError('Tarjeta no encontrada', 404);
    if (card.status === 'blocked') throw new DomainError('La tarjeta está bloqueada');
    card.internationalEnabled = true;
    data.notices.push(notice);
    return { noticeId: randomUUID() };
  }

  async blockCard(uid: string, cardId: string) {
    const card = this.user(uid).cards.get(cardId);
    if (!card) throw new DomainError('Tarjeta no encontrada', 404);
    if (card.status === 'blocked') throw new DomainError('La tarjeta ya está bloqueada');
    card.status = 'blocked';
    return { cardId };
  }

  async appendAudit(uid: string, entry: Omit<AuditEntry, 'id' | 'at'>) {
    this.user(uid).audit.unshift({ ...entry, id: randomUUID(), at: new Date().toISOString() });
  }
  async listAudit(uid: string, limit: number) {
    return this.user(uid).audit.slice(0, limit);
  }
}
