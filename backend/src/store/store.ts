import type {
  Account,
  AuditEntry,
  Bank,
  Card,
  Favorite,
  Movement,
  PaymentFavorite,
  PendingAction,
  ServiceProvider,
  TransferPlan,
  TransferResult,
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

  listBanks(): Promise<Bank[]>;
  getBank(bankId: string): Promise<Bank | null>;

  /** Todos los servicios/operadores del catálogo (activos o no). */
  listProviders(): Promise<ServiceProvider[]>;

  listPaymentFavorites(uid: string): Promise<PaymentFavorite[]>;
  /** El id es determinista (tipo + proveedor + referencia): guardar dos veces lo mismo no duplica. */
  savePaymentFavorite(uid: string, favorite: PaymentFavorite): Promise<void>;
  deletePaymentFavorite(uid: string, favoriteId: string): Promise<boolean>;

  /** Publica las cuentas del usuario en el directorio para que otros puedan transferirle. */
  syncDirectory(uid: string): Promise<void>;
  /** Busca el dueño de una cuenta BAM por su número (solo dígitos). */
  findAccountOwner(accountNumber: string): Promise<{ uid: string; accountId: string } | null>;

  listFavorites(uid: string): Promise<Favorite[]>;
  /** El id es determinista (tipo + banco + cuenta): guardar dos veces el mismo destino no duplica. */
  saveFavorite(uid: string, favorite: Favorite): Promise<void>;
  deleteFavorite(uid: string, favoriteId: string): Promise<boolean>;

  /**
   * Ejecuta una transferencia completa en una sola transacción: valida, debita, acredita
   * (propia o de otro usuario BAM; ACH solo debita) y registra los movimientos. Idempotente por `requestId`.
   */
  executeTransfer(uid: string, plan: TransferPlan): Promise<TransferResult>;
  /** Transferencia ya ejecutada con ese requestId (para responder reintentos antes de validar de nuevo). */
  getTransfer(uid: string, requestId: string): Promise<{ result: TransferResult; fingerprint: string } | null>;

  appendAudit(uid: string, entry: Omit<AuditEntry, 'id' | 'at'>): Promise<void>;
  listAudit(uid: string, limit: number): Promise<AuditEntry[]>;
}
