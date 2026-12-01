import { randomUUID } from 'node:crypto';
import {
  DomainError,
  type Account,
  type AuditEntry,
  type Bank,
  type Card,
  type Favorite,
  type Movement,
  type PaymentFavorite,
  type PendingAction,
  type ServiceProvider,
  type TransferPlan,
  type TransferResult,
} from '../types.js';
import type { Store, TransferInput, TravelNotice } from './store.js';

interface UserData {
  accounts: Map<string, Account>;
  movements: Map<string, Movement[]>;
  cards: Map<string, Card>;
  actions: Map<string, PendingAction>;
  audit: AuditEntry[];
  notices: TravelNotice[];
  favorites: Map<string, Favorite>;
  paymentFavorites: Map<string, PaymentFavorite>;
}

export const REUSED_REQUEST = 'El identificador de la solicitud ya se usó con otros datos';
const digits = (v: string) => v.replace(/\D/g, '');

export const round = (n: number) => Math.round(n * 100) / 100;

export class MemoryStore implements Store {
  private users = new Map<string, UserData>();
  private banks: Bank[] = [];
  private providers: ServiceProvider[] = [];
  private transfers = new Map<string, { result: TransferResult; fingerprint: string }>();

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
        favorites: new Map(),
        paymentFavorites: new Map(),
      };
      this.users.set(uid, data);
    }
    return data;
  }

  setProviders(providers: ServiceProvider[]) {
    this.providers = providers.map((p) => ({ ...p, kinds: [...p.kinds] }));
  }

  setBanks(banks: Bank[]) {
    this.banks = banks.map((b) => ({ ...b }));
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

  async listProviders() {
    return [...this.providers].sort((a, b) => a.order - b.order).map((p) => ({ ...p, kinds: [...p.kinds] }));
  }

  async listPaymentFavorites(uid: string) {
    return [...this.user(uid).paymentFavorites.values()]
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((f) => ({ ...f }));
  }
  async savePaymentFavorite(uid: string, favorite: PaymentFavorite) {
    this.user(uid).paymentFavorites.set(favorite.id, { ...favorite });
  }
  async deletePaymentFavorite(uid: string, favoriteId: string) {
    return this.user(uid).paymentFavorites.delete(favoriteId);
  }

  async listBanks() {
    return [...this.banks].sort((a, b) => a.order - b.order).map((b) => ({ ...b }));
  }
  async getBank(bankId: string) {
    const bank = this.banks.find((b) => b.id === bankId);
    return bank ? { ...bank } : null;
  }

  async syncDirectory() {
    // La búsqueda recorre los usuarios en memoria; no hay directorio aparte.
  }
  async findAccountOwner(accountNumber: string) {
    for (const [uid, data] of this.users) {
      for (const account of data.accounts.values()) {
        if (digits(account.number) === accountNumber || account.id === accountNumber) {
          return { uid, accountId: account.id };
        }
      }
    }
    return null;
  }

  async listFavorites(uid: string) {
    return [...this.user(uid).favorites.values()]
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt))
      .map((f) => ({ ...f }));
  }
  async saveFavorite(uid: string, favorite: Favorite) {
    this.user(uid).favorites.set(favorite.id, { ...favorite });
  }
  async deleteFavorite(uid: string, favoriteId: string) {
    return this.user(uid).favorites.delete(favoriteId);
  }

  async executeTransfer(uid: string, plan: TransferPlan): Promise<TransferResult> {
    const key = `${uid}:${plan.requestId}`;
    const previous = this.transfers.get(key);
    if (previous) {
      if (previous.fingerprint !== plan.fingerprint) throw new DomainError(REUSED_REQUEST, 409);
      return { ...previous.result, duplicate: true };
    }

    const data = this.user(uid);
    const from = data.accounts.get(plan.fromAccountId);
    if (!from) throw new DomainError('Cuenta origen no encontrada', 404);
    if (from.status !== 'active') throw new DomainError('La cuenta origen no está activa');

    let to: Account | undefined;
    let toData: UserData | undefined;
    // Solo propias y de terceros acreditan una cuenta; ACH y servicios solo debitan (el destino es externo).
    if (plan.to.type === 'own' || plan.to.type === 'third_party') {
      toData = plan.to.type === 'own' ? data : this.users.get(plan.to.uid);
      to = toData?.accounts.get(plan.to.accountId);
      if (!to) throw new DomainError('Cuenta destino no encontrada', 404);
      if (to.id === from.id && toData === data) throw new DomainError('Las cuentas deben ser distintas');
      if (to.status !== 'active') throw new DomainError('La cuenta destino no está activa');
      if (to.currency !== from.currency) throw new DomainError('Las cuentas deben tener la misma moneda');
    }
    if (from.balance < plan.amount) throw new DomainError('Saldo insuficiente');

    const now = new Date().toISOString();
    const record = (owner: UserData, account: Account, type: 'debit' | 'credit', description: string) => {
      account.balance = round(account.balance + (type === 'credit' ? plan.amount : -plan.amount));
      const list = owner.movements.get(account.id) ?? [];
      list.unshift({
        id: randomUUID(),
        type,
        amount: plan.amount,
        description,
        category: plan.category ?? 'transferencia',
        createdAt: now,
        balanceAfter: account.balance,
      });
      owner.movements.set(account.id, list);
    };
    record(data, from, 'debit', plan.description);
    if (to && toData) record(toData, to, 'credit', plan.toDescription ?? plan.description);

    const result: TransferResult = {
      transferId: plan.requestId,
      kind: plan.kind,
      amount: plan.amount,
      currency: from.currency,
      fromAccountId: from.id,
      fromBalance: from.balance,
      createdAt: now,
      duplicate: false,
    };
    this.transfers.set(key, { result, fingerprint: plan.fingerprint });
    return { ...result };
  }

  async getTransfer(uid: string, requestId: string) {
    const found = this.transfers.get(`${uid}:${requestId}`);
    return found ? { result: { ...found.result }, fingerprint: found.fingerprint } : null;
  }

  async appendAudit(uid: string, entry: Omit<AuditEntry, 'id' | 'at'>) {
    this.user(uid).audit.unshift({ ...entry, id: randomUUID(), at: new Date().toISOString() });
  }
  async listAudit(uid: string, limit: number) {
    return this.user(uid).audit.slice(0, limit);
  }
}
