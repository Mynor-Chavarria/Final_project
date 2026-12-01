export type AccountType = 'monetaria' | 'ahorro' | 'credito';
export type AccountStatus = 'active' | 'blocked';

export interface Account {
  id: string;
  name: string;
  type: AccountType;
  number: string;
  holderName: string;
  balance: number;
  currency: string;
  /** Solo lectura para el agente: una cuenta no activa no admite operaciones. */
  status: AccountStatus;
}

export interface Movement {
  id: string;
  type: 'credit' | 'debit';
  amount: number;
  description: string;
  category: string;
  createdAt: string;
  balanceAfter: number;
}

export interface Card {
  id: string;
  accountId: string;
  brand: string;
  last4: string;
  status: 'active' | 'blocked';
  internationalEnabled: boolean;
  /** Solo tarjetas de crédito: número, saldo disponible, límite y moneda. */
  number?: string;
  balance?: number;
  creditLimit?: number;
  currency?: string;
}

export type ActionKind = 'travel_notice' | 'deposit' | 'service_payment' | 'card_block';
export type ActionStatus = 'pending' | 'executed' | 'rejected' | 'expired';

export interface PendingAction {
  id: string;
  kind: ActionKind;
  params: Record<string, unknown>;
  summary: string;
  status: ActionStatus;
  createdAt: string;
  expiresAt: string;
  result?: Record<string, unknown>;
}

export type AuditEvent =
  | 'tool_called'
  | 'action_prepared'
  | 'action_approved'
  | 'action_rejected'
  | 'action_executed'
  | 'action_failed'
  | 'chat_started'
  | 'llm_response'
  | 'tool_result'
  | 'chat_finished'
  | 'chat_failed'
  | 'transfer_executed'
  | 'transfer_failed';

export interface AuditEntry {
  id: string;
  at: string;
  actor: 'agent' | 'user' | 'system';
  event: AuditEvent;
  tool?: string;
  params?: Record<string, unknown>;
  outcome?: string;
  /** Agrupa todos los pasos de una misma conversación con el agente. */
  traceId?: string;
  /** Orden dentro del trace y paso del bucle del agente (0 = primera llamada al LLM). */
  seq?: number;
  step?: number;
  detail?: Record<string, unknown>;
}

export class DomainError extends Error {
  constructor(
    message: string,
    readonly status = 400,
  ) {
    super(message);
  }
}

export interface Bank {
  id: string;
  name: string;
  code: string;
  active: boolean;
  order: number;
}

export type TransferKind = 'own' | 'third_party' | 'ach';
export type FavoriteKind = 'third_party' | 'ach';
export type DestAccountType = 'monetaria' | 'ahorro';

export interface Favorite {
  id: string;
  kind: FavoriteKind;
  alias: string;
  accountNumber: string;
  holderName: string;
  accountType: DestAccountType;
  currency: string;
  /** Solo ACH. */
  bankId?: string;
  bankName?: string;
  createdAt: string;
}

export type TransferDestination =
  | { type: 'own'; accountId: string }
  | { type: 'third_party'; uid: string; accountId: string }
  | {
      type: 'ach';
      bankId: string;
      bankName: string;
      accountNumber: string;
      holderName: string;
      accountType: DestAccountType;
    };

export interface TransferPlan {
  /** Id de idempotencia generado por el cliente: reintentar no duplica la transferencia. */
  requestId: string;
  kind: TransferKind;
  /** Huella de los datos de la solicitud: un mismo requestId con otros datos se rechaza. */
  fingerprint: string;
  fromAccountId: string;
  amount: number;
  /** Descripción del movimiento en la cuenta de origen. */
  description: string;
  /** Descripción del movimiento en la cuenta destino (solo own / third_party). */
  toDescription?: string;
  to: TransferDestination;
}

export interface TransferResult {
  transferId: string;
  kind: TransferKind;
  amount: number;
  currency: string;
  fromAccountId: string;
  fromBalance: number;
  createdAt: string;
  /** true si ya se había ejecutado con ese requestId. */
  duplicate: boolean;
}
