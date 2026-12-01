import type {
  Account,
  AuditEntry,
  Card,
  Movement,
  PendingAction,
} from '../types.js';

export interface TravelNotice {
  cardId: string;
  country: string;
  from: string;
  to: string;
}

export interface TransferInput {
  fromAccountId?: string;
  toAccountId?: string;
  amount: number;
  description: string;
  category: string;
}

/**
 * Persistencia. `applyTransfer` y `applyTravelNotice` deben ser atómicas
 * y validar de nuevo saldo / estado dentro de la transacción.
 */
export interface Store {
  listAccounts(uid: string): Promise<Account[]>;
  getAccount(uid: string, accountId: string): Promise<Account | null>;
  listMovements(uid: string, accountId: string, limit: number): Promise<Movement[]>;
  listCards(uid: string): Promise<Card[]>;
  getCard(uid: string, cardId: string): Promise<Card | null>;
  listCardMovements(uid: string, cardId: string, limit: number): Promise<Movement[]>;

  savePendingAction(uid: string, action: PendingAction): Promise<void>;
  getPendingAction(uid: string, id: string): Promise<PendingAction | null>;
  listPendingActions(uid: string): Promise<PendingAction[]>;
  updatePendingAction(uid: string, id: string, patch: Partial<PendingAction>): Promise<void>;

  /** Debita `fromAccountId` (si existe) y acredita `toAccountId` (si existe). */
  applyTransfer(uid: string, input: TransferInput): Promise<{ balances: Record<string, number> }>;
  applyTravelNotice(uid: string, notice: TravelNotice): Promise<{ noticeId: string }>;
  /** Bloquea la tarjeta. No existe la operación inversa: desbloquear se hace con el banco. */
  blockCard(uid: string, cardId: string): Promise<{ cardId: string }>;

  appendAudit(uid: string, entry: Omit<AuditEntry, 'id' | 'at'>): Promise<void>;
  listAudit(uid: string, limit: number): Promise<AuditEntry[]>;
}
