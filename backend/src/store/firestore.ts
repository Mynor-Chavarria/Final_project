import { randomUUID } from 'node:crypto';
import { getFirestore, Timestamp, type DocumentData, type Firestore } from 'firebase-admin/firestore';
import {
  DomainError,
  type Account,
  type AccountType,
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
import { REUSED_REQUEST, round } from './memory.js';
import { debitCardDoc, debitCardId, toCard } from './cards.js';
import type { Store, TransferInput, TravelNotice } from './store.js';

const typeFromProduct = (p: number): AccountType =>
  p === 20 ? 'credito' : p === 4 ? 'ahorro' : 'monetaria';

const accountNames: Record<AccountType, string> = {
  monetaria: 'Cuenta Monetaria',
  ahorro: 'Cuenta de Ahorro',
  credito: 'Tarjeta de Crédito',
};

const iso = (v: unknown) =>
  v instanceof Timestamp ? v.toDate().toISOString() : typeof v === 'string' ? v : new Date().toISOString();

export class FirestoreStore implements Store {
  constructor(private db: Firestore = getFirestore()) {}

  private u(uid: string) {
    return this.db.collection('users').doc(uid);
  }

  private toAccount(id: string, d: DocumentData): Account {
    const type = typeFromProduct(Number(d.productType));
    return {
      id,
      name: accountNames[type],
      type,
      number: String(d.accountNumber ?? id),
      holderName: String(d.accountHolderName ?? ''),
      balance: Number(d.availableBalance ?? 0),
      currency: String(d.currency ?? 'GTQ'),
      // Las cuentas existentes no tienen el campo: se consideran activas.
      status: d.status === undefined || d.status === 'active' ? 'active' : 'blocked',
    };
  }

  private toAction(id: string, d: DocumentData): PendingAction {
    return {
      id,
      kind: d.kind,
      params: d.params ?? {},
      summary: d.summary,
      status: d.status,
      createdAt: iso(d.createdAt),
      expiresAt: iso(d.expiresAt),
      result: d.result,
    };
  }

  async listAccounts(uid: string) {
    const snap = await this.u(uid).collection('accounts').orderBy('productType').get();
    return snap.docs.map((d) => this.toAccount(d.id, d.data()));
  }

  async getAccount(uid: string, id: string) {
    const doc = await this.u(uid).collection('accounts').doc(id).get();
    return doc.exists ? this.toAccount(doc.id, doc.data()!) : null;
  }

  async listMovements(uid: string, accountId: string, limit: number): Promise<Movement[]> {
    const snap = await this.u(uid)
      .collection('accounts')
      .doc(accountId)
      .collection('movements')
      .orderBy('date', 'desc')
      .limit(limit)
      .get();
    return snap.docs.map((d) => this.toMovement(d.id, d.data()));
  }

  private toMovement(id: string, m: DocumentData): Movement {
    return {
      id,
      type: m.type === 'credit' ? 'credit' : 'debit',
      amount: Number(m.amount ?? 0),
      description: String(m.description ?? ''),
      category: String(m.category ?? ''),
      createdAt: iso(m.date),
      balanceAfter: Number(m.balanceAfter ?? 0),
    };
  }

  // Las tarjetas de débito no se guardan en la app: se crean una vez por cada cuenta monetaria.
  async listCards(uid: string): Promise<Card[]> {
    const col = this.u(uid).collection('cards');
    const [cardsSnap, accountsSnap] = await Promise.all([col.get(), this.u(uid).collection('accounts').get()]);
    const cards = cardsSnap.docs.map((d) => toCard(d.id, d.data()));

    for (const acc of accountsSnap.docs) {
      if (Number(acc.data().productType) !== 3 || cards.some((c) => c.accountId === acc.id)) continue;
      const doc = debitCardDoc(acc.id, acc.data().accountNumber);
      await col.doc(debitCardId(acc.id)).set(doc);
      cards.push(toCard(debitCardId(acc.id), doc));
    }
    return cards;
  }

  async getCard(uid: string, id: string): Promise<Card | null> {
    const doc = await this.u(uid).collection('cards').doc(id).get();
    return doc.exists ? toCard(doc.id, doc.data()!) : null;
  }

  async listCardMovements(uid: string, cardId: string, limit: number): Promise<Movement[]> {
    const snap = await this.u(uid)
      .collection('cards')
      .doc(cardId)
      .collection('movements')
      .orderBy('date', 'desc')
      .limit(limit)
      .get();
    return snap.docs.map((d) => this.toMovement(d.id, d.data()));
  }

  async savePendingAction(uid: string, a: PendingAction) {
    await this.u(uid)
      .collection('pendingActions')
      .doc(a.id)
      .set({
        kind: a.kind,
        params: a.params,
        summary: a.summary,
        status: a.status,
        createdAt: Timestamp.fromDate(new Date(a.createdAt)),
        expiresAt: Timestamp.fromDate(new Date(a.expiresAt)),
      });
  }

  async getPendingAction(uid: string, id: string) {
    const doc = await this.u(uid).collection('pendingActions').doc(id).get();
    return doc.exists ? this.toAction(doc.id, doc.data()!) : null;
  }

  async listPendingActions(uid: string) {
    const snap = await this.u(uid).collection('pendingActions').where('status', '==', 'pending').get();
    return snap.docs.map((d) => this.toAction(d.id, d.data()));
  }

  async updatePendingAction(uid: string, id: string, patch: Partial<PendingAction>) {
    const { createdAt, expiresAt, ...rest } = patch;
    const data: DocumentData = { ...rest };
    if (createdAt) data.createdAt = Timestamp.fromDate(new Date(createdAt));
    if (expiresAt) data.expiresAt = Timestamp.fromDate(new Date(expiresAt));
    await this.u(uid).collection('pendingActions').doc(id).update(data);
  }

  async applyTransfer(uid: string, input: TransferInput) {
    const accounts = this.u(uid).collection('accounts');
    return this.db.runTransaction(async (tx) => {
      const fromRef = input.fromAccountId ? accounts.doc(input.fromAccountId) : undefined;
      const toRef = input.toAccountId ? accounts.doc(input.toAccountId) : undefined;
      const fromSnap = fromRef ? await tx.get(fromRef) : undefined;
      const toSnap = toRef ? await tx.get(toRef) : undefined;
      if (fromRef && !fromSnap?.exists) throw new DomainError('Cuenta origen no encontrada', 404);
      if (toRef && !toSnap?.exists) throw new DomainError('Cuenta destino no encontrada', 404);

      const fromBalance = fromSnap ? Number(fromSnap.data()!.availableBalance ?? 0) : 0;
      if (fromSnap && fromBalance < input.amount) throw new DomainError('Saldo insuficiente');
      for (const snap of [fromSnap, toSnap]) {
        const status = snap?.data()?.status;
        if (snap && status !== undefined && status !== 'active') throw new DomainError('La cuenta no está activa');
      }

      const balances: Record<string, number> = {};
      const write = (ref: typeof fromRef, current: number, type: 'debit' | 'credit') => {
        if (!ref) return;
        const next = round(current + (type === 'credit' ? input.amount : -input.amount));
        balances[ref.id] = next;
        tx.update(ref, {
          availableBalance: next,
          currentBalance: next,
          updatedAt: Timestamp.now(),
        });
        tx.set(ref.collection('movements').doc(randomUUID()), {
          date: Timestamp.now(),
          type,
          amount: input.amount,
          description: input.description,
          category: input.category,
          balanceAfter: next,
          source: 'agent',
        });
      };
      write(fromRef, fromBalance, 'debit');
      write(toRef, toSnap ? Number(toSnap.data()!.availableBalance ?? 0) : 0, 'credit');
      return { balances };
    });
  }

  async applyTravelNotice(uid: string, notice: TravelNotice) {
    const cardRef = this.u(uid).collection('cards').doc(notice.cardId);
    const noticeRef = this.u(uid).collection('travelNotices').doc();
    return this.db.runTransaction(async (tx) => {
      const card = await tx.get(cardRef);
      if (!card.exists) throw new DomainError('Tarjeta no encontrada', 404);
      if (card.data()!.status === 'blocked') throw new DomainError('La tarjeta está bloqueada');
      tx.update(cardRef, { internationalEnabled: true });
      tx.set(noticeRef, { ...notice, createdAt: Timestamp.now() });
      return { noticeId: noticeRef.id };
    });
  }

  async blockCard(uid: string, cardId: string) {
    const cardRef = this.u(uid).collection('cards').doc(cardId);
    return this.db.runTransaction(async (tx) => {
      const card = await tx.get(cardRef);
      if (!card.exists) throw new DomainError('Tarjeta no encontrada', 404);
      if (card.data()!.status === 'blocked') throw new DomainError('La tarjeta ya está bloqueada');
      tx.update(cardRef, { status: 'blocked', blockedAt: Timestamp.now() });
      return { cardId };
    });
  }

  async listProviders(): Promise<ServiceProvider[]> {
    const snap = await this.db.collection('serviceProviders').get();
    return snap.docs
      .map((d) => ({
        id: d.id,
        name: String(d.data().name ?? d.id),
        category: (d.data().category ?? 'otros') as ServiceProvider['category'],
        kinds: Array.isArray(d.data().kinds) ? (d.data().kinds as ServiceProvider['kinds']) : (['service'] as ServiceProvider['kinds']),
        active: d.data().active !== false,
        order: Number(d.data().order ?? 999),
      }))
      .sort((a, b) => a.order - b.order);
  }

  async listPaymentFavorites(uid: string): Promise<PaymentFavorite[]> {
    const snap = await this.u(uid).collection('paymentFavorites').get();
    return snap.docs
      .map((d) => ({ ...(d.data() as Omit<PaymentFavorite, 'id' | 'createdAt'>), id: d.id, createdAt: iso(d.data().createdAt) }))
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async savePaymentFavorite(uid: string, favorite: PaymentFavorite) {
    const { id, createdAt, ...data } = favorite;
    await this.u(uid).collection('paymentFavorites').doc(id).set({ ...data, createdAt: Timestamp.fromDate(new Date(createdAt)) });
  }

  async deletePaymentFavorite(uid: string, favoriteId: string) {
    const ref = this.u(uid).collection('paymentFavorites').doc(favoriteId);
    if (!(await ref.get()).exists) return false;
    await ref.delete();
    return true;
  }

  async listBanks(): Promise<Bank[]> {
    const snap = await this.db.collection('banks').get();
    return snap.docs
      .map((d) => this.toBank(d.id, d.data()))
      .sort((a, b) => a.order - b.order);
  }

  async getBank(bankId: string): Promise<Bank | null> {
    const doc = await this.db.collection('banks').doc(bankId).get();
    return doc.exists ? this.toBank(doc.id, doc.data()!) : null;
  }

  private toBank(id: string, d: DocumentData): Bank {
    return {
      id,
      name: String(d.name ?? id),
      code: String(d.code ?? id),
      active: d.active !== false,
      order: Number(d.order ?? 999),
    };
  }

  // Directorio `accountDirectory/{numero}` -> dueño de la cuenta. Permite transferir a otros usuarios BAM
  // sin recorrer todos los usuarios. Solo guarda el uid y el id; el nombre y el saldo se leen de la cuenta real.
  // Quien reclama primero un número se lo queda: así nadie puede apropiarse de un número ya registrado.
  async syncDirectory(uid: string) {
    const accounts = await this.u(uid).collection('accounts').get();
    for (const acc of accounts.docs) {
      const number = String(acc.data().accountNumber ?? acc.id).replace(/\D/g, '');
      if (!number) continue;
      const ref = this.db.collection('accountDirectory').doc(number);
      const current = await ref.get();
      if (current.exists && current.data()!.uid !== uid) {
        console.warn(`Número de cuenta ${number} duplicado: ya pertenece a otro usuario, se omite.`);
        continue;
      }
      if (!current.exists || current.data()!.accountId !== acc.id) await ref.set({ uid, accountId: acc.id });
    }
  }

  async findAccountOwner(accountNumber: string) {
    const doc = await this.db.collection('accountDirectory').doc(accountNumber).get();
    if (!doc.exists) return null;
    const { uid, accountId } = doc.data() as { uid: string; accountId: string };
    return { uid, accountId };
  }

  async listFavorites(uid: string): Promise<Favorite[]> {
    const snap = await this.u(uid).collection('favorites').get();
    return snap.docs
      .map((d) => ({ ...(d.data() as Omit<Favorite, 'id' | 'createdAt'>), id: d.id, createdAt: iso(d.data().createdAt) }))
      .sort((a, b) => b.createdAt.localeCompare(a.createdAt));
  }

  async saveFavorite(uid: string, favorite: Favorite) {
    const { id, createdAt, ...data } = favorite;
    await this.u(uid).collection('favorites').doc(id).set({ ...data, createdAt: Timestamp.fromDate(new Date(createdAt)) });
  }

  async deleteFavorite(uid: string, favoriteId: string) {
    const ref = this.u(uid).collection('favorites').doc(favoriteId);
    if (!(await ref.get()).exists) return false;
    await ref.delete();
    return true;
  }

  async executeTransfer(uid: string, plan: TransferPlan): Promise<TransferResult> {
    const accounts = this.u(uid).collection('accounts');
    const recordRef = this.u(uid).collection('transfers').doc(plan.requestId);
    const fromRef = accounts.doc(plan.fromAccountId);
    const toRef =
      plan.to.type === 'own'
        ? accounts.doc(plan.to.accountId)
        : plan.to.type === 'third_party'
          ? this.u(plan.to.uid).collection('accounts').doc(plan.to.accountId)
          : undefined;

    return this.db.runTransaction(async (tx) => {
      // Firestore exige todas las lecturas antes de cualquier escritura.
      const [recordSnap, fromSnap, toSnap] = await Promise.all([
        tx.get(recordRef),
        tx.get(fromRef),
        toRef ? tx.get(toRef) : Promise.resolve(undefined),
      ]);

      if (recordSnap.exists) {
        const r = recordSnap.data()!;
        if (r.fingerprint !== plan.fingerprint) throw new DomainError(REUSED_REQUEST, 409);
        return { ...(r.result as TransferResult), createdAt: iso(r.createdAt), duplicate: true };
      }
      if (!fromSnap.exists) throw new DomainError('Cuenta origen no encontrada', 404);
      const from = fromSnap.data()!;
      const isActive = (d: DocumentData) => d.status === undefined || d.status === 'active';
      if (!isActive(from)) throw new DomainError('La cuenta origen no está activa');

      if (toRef) {
        if (!toSnap?.exists) throw new DomainError('Cuenta destino no encontrada', 404);
        if (toRef.path === fromRef.path) throw new DomainError('Las cuentas deben ser distintas');
        const to = toSnap.data()!;
        if (!isActive(to)) throw new DomainError('La cuenta destino no está activa');
        if (String(to.currency ?? 'GTQ') !== String(from.currency ?? 'GTQ')) {
          throw new DomainError('Las cuentas deben tener la misma moneda');
        }
      }

      const fromBalance = Number(from.availableBalance ?? 0);
      if (fromBalance < plan.amount) throw new DomainError('Saldo insuficiente');

      const now = Timestamp.now();
      const move = (
        ref: typeof fromRef,
        current: number,
        type: 'debit' | 'credit',
        description: string,
      ) => {
        const next = round(current + (type === 'credit' ? plan.amount : -plan.amount));
        tx.update(ref, { availableBalance: next, currentBalance: next, updatedAt: now });
        tx.set(ref.collection('movements').doc(randomUUID()), {
          date: now,
          type,
          amount: plan.amount,
          description,
          category: plan.category ?? 'transferencia',
          balanceAfter: next,
          source: plan.to.type === 'service' ? 'payment' : 'transfer',
          transferId: plan.requestId,
        });
        return next;
      };

      const fromNext = move(fromRef, fromBalance, 'debit', plan.description);
      if (toRef && toSnap) {
        move(toRef, Number(toSnap.data()!.availableBalance ?? 0), 'credit', plan.toDescription ?? plan.description);
      }

      const result: TransferResult = {
        transferId: plan.requestId,
        kind: plan.kind,
        amount: plan.amount,
        currency: String(from.currency ?? 'GTQ'),
        fromAccountId: plan.fromAccountId,
        fromBalance: fromNext,
        createdAt: now.toDate().toISOString(),
        duplicate: false,
      };
      tx.set(recordRef, { result, fingerprint: plan.fingerprint, createdAt: now, description: plan.description, destination: plan.to });
      return result;
    });
  }

  async getTransfer(uid: string, requestId: string) {
    const doc = await this.u(uid).collection('transfers').doc(requestId).get();
    if (!doc.exists) return null;
    const r = doc.data()!;
    return { result: { ...(r.result as TransferResult), createdAt: iso(r.createdAt) }, fingerprint: String(r.fingerprint ?? '') };
  }

  async appendAudit(uid: string, entry: Omit<AuditEntry, 'id' | 'at'>) {
    await this.u(uid).collection('auditLog').add({ ...entry, at: Timestamp.now() });
  }

  async listAudit(uid: string, limit: number): Promise<AuditEntry[]> {
    const snap = await this.u(uid).collection('auditLog').orderBy('at', 'desc').limit(limit).get();
    return snap.docs.map((d) => ({ ...(d.data() as AuditEntry), id: d.id, at: iso(d.data().at) }));
  }
}
