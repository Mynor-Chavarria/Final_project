import { randomUUID } from 'node:crypto';
import { accountLabel, DEFAULT_LOCALE, money, texts, type Locale } from '../i18n.js';
import type { Store } from '../store/store.js';
import { DomainError, type ActionKind, type PendingAction } from '../types.js';
import { ProviderCatalog } from './provider-catalog.js';

export const MAX_AMOUNT = 10_000;
const TTL_MS = 5 * 60 * 1000;

const q = (n: number) => `Q${n.toLocaleString('es-GT', { minimumFractionDigits: 2 })}`;

export interface TravelParams {
  cardId: string;
  country: string;
  from: string;
  to: string;
}
export interface DepositParams {
  toAccountId: string;
  fromAccountId?: string;
  amount: number;
}
export interface PaymentParams {
  fromAccountId: string;
  providerId: string;
  contractNumber: string;
  amount: number;
}

export interface CardBlockParams {
  cardId: string;
}

const today = () => new Date().toISOString().slice(0, 10);
const isDate = (s: string) => /^\d{4}-\d{2}-\d{2}$/.test(s) && !Number.isNaN(Date.parse(s));

export function checkAmount(amount: number) {
  if (!Number.isFinite(amount) || amount <= 0) throw new DomainError('El monto debe ser mayor a cero');
  if (amount > MAX_AMOUNT) throw new DomainError(`El monto máximo por operación es ${q(MAX_AMOUNT)}`);
}

const requireActive = (account: { status: string; name: string; number: string }) => {
  if (account.status !== 'active') throw new DomainError(`${account.name} (${account.number}) no está activa`);
};

/** Valida y devuelve el resumen legible en el idioma del usuario. Se invoca al preparar y de nuevo al ejecutar. */
async function validate(
  store: Store,
  uid: string,
  kind: ActionKind,
  p: Record<string, unknown>,
  locale: Locale = DEFAULT_LOCALE,
) {
  const t = texts[locale];
  const label = (a: { type: Parameters<typeof accountLabel>[0]; number: string }) =>
    `${accountLabel(a.type, locale)} (${a.number})`;

  if (kind === 'card_block') {
    const b = p as unknown as CardBlockParams;
    const card = await store.getCard(uid, b.cardId);
    if (!card) throw new DomainError('Tarjeta no encontrada', 404);
    if (card.status === 'blocked') throw new DomainError('La tarjeta ya está bloqueada');
    return t.cardBlock(card.brand, card.last4);
  }

  if (kind === 'travel_notice') {
    const trip = p as unknown as TravelParams;
    const card = await store.getCard(uid, trip.cardId);
    if (!card) throw new DomainError('Tarjeta no encontrada', 404);
    if (card.status === 'blocked') throw new DomainError('La tarjeta está bloqueada');
    if (!trip.country?.trim()) throw new DomainError('Indica el país de destino');
    if (!isDate(trip.from) || !isDate(trip.to)) throw new DomainError('Fechas inválidas (use AAAA-MM-DD)');
    if (trip.from > trip.to) throw new DomainError('La fecha de inicio debe ser anterior a la de fin');
    if (trip.to < today()) throw new DomainError('El viaje no puede estar en el pasado');
    return t.travelNotice(trip.country, trip.from, trip.to, card.last4);
  }

  if (kind === 'deposit') {
    const d = p as unknown as DepositParams;
    checkAmount(d.amount);
    const to = await store.getAccount(uid, d.toAccountId);
    if (!to) throw new DomainError('Cuenta destino no encontrada', 404);
    requireActive(to);
    if (!d.fromAccountId) return t.deposit(money(d.amount, locale), label(to));
    if (d.fromAccountId === d.toAccountId) throw new DomainError('Las cuentas deben ser distintas');
    const from = await store.getAccount(uid, d.fromAccountId);
    if (!from) throw new DomainError('Cuenta origen no encontrada', 404);
    requireActive(from);
    if (from.type === 'credito') throw new DomainError('No se puede transferir desde una tarjeta de crédito');
    if (from.balance < d.amount) throw new DomainError('Saldo insuficiente');
    return t.transfer(money(d.amount, locale), label(from), label(to));
  }

  const s = p as unknown as PaymentParams;
  checkAmount(s.amount);
  const provider = await ProviderCatalog.for(store).get(s.providerId, 'service');
  if (!provider) throw new DomainError('Proveedor de servicio no encontrado', 404);
  if (!s.contractNumber?.trim()) throw new DomainError('Indica el número de contrato o contador');
  const from = await store.getAccount(uid, s.fromAccountId);
  if (!from) throw new DomainError('Cuenta origen no encontrada', 404);
  requireActive(from);
  if (from.type === 'credito') throw new DomainError('Paga desde una cuenta monetaria o de ahorro');
  if (from.balance < s.amount) throw new DomainError('Saldo insuficiente');
  return t.servicePayment(money(s.amount, locale), provider.name, s.contractNumber, label(from));
}

export class ActionService {
  private inflight = new Set<string>();

  constructor(private store: Store) {}

  async prepare(
    uid: string,
    kind: ActionKind,
    params: Record<string, unknown>,
    locale: Locale = DEFAULT_LOCALE,
  ): Promise<PendingAction> {
    const summary = await validate(this.store, uid, kind, params, locale);
    const now = Date.now();
    const action: PendingAction = {
      id: randomUUID(),
      kind,
      params,
      summary,
      status: 'pending',
      createdAt: new Date(now).toISOString(),
      expiresAt: new Date(now + TTL_MS).toISOString(),
    };
    await this.store.savePendingAction(uid, action);
    await this.store.appendAudit(uid, {
      actor: 'agent',
      event: 'action_prepared',
      tool: kind,
      params,
      outcome: summary,
    });
    return action;
  }

  private async load(uid: string, id: string) {
    const action = await this.store.getPendingAction(uid, id);
    if (!action) throw new DomainError('Acción no encontrada', 404);
    return action;
  }

  async approve(uid: string, id: string) {
    const action = await this.load(uid, id);
    if (action.status === 'executed') return { status: 'executed' as const, summary: action.summary, result: action.result ?? {} };
    if (action.status !== 'pending') throw new DomainError(`La acción ya fue ${action.status}`, 409);
    if (Date.parse(action.expiresAt) < Date.now()) {
      await this.store.updatePendingAction(uid, id, { status: 'expired' });
      throw new DomainError('La acción expiró, solicítala de nuevo', 410);
    }
    if (this.inflight.has(id)) throw new DomainError('La acción ya se está procesando', 409);
    this.inflight.add(id);
    await this.store.appendAudit(uid, { actor: 'user', event: 'action_approved', tool: action.kind, params: { actionId: id } });

    try {
      // Se vuelve a validar (saldo, estado...) pero se conserva el resumen que el usuario vio al preparar.
      await validate(this.store, uid, action.kind, action.params);
      const summary = action.summary;
      const result = await this.execute(uid, action);
      await this.store.updatePendingAction(uid, id, { status: 'executed', result });
      await this.store.appendAudit(uid, { actor: 'system', event: 'action_executed', tool: action.kind, params: { actionId: id }, outcome: summary });
      return { status: 'executed' as const, summary, result };
    } catch (error) {
      await this.store.appendAudit(uid, {
        actor: 'system',
        event: 'action_failed',
        tool: action.kind,
        params: { actionId: id },
        outcome: error instanceof Error ? error.message : 'error',
      });
      throw error;
    } finally {
      this.inflight.delete(id);
    }
  }

  async reject(uid: string, id: string) {
    const action = await this.load(uid, id);
    if (action.status !== 'pending') throw new DomainError(`La acción ya fue ${action.status}`, 409);
    await this.store.updatePendingAction(uid, id, { status: 'rejected' });
    await this.store.appendAudit(uid, { actor: 'user', event: 'action_rejected', tool: action.kind, params: { actionId: id } });
    return { status: 'rejected' as const };
  }

  private async execute(uid: string, action: PendingAction): Promise<Record<string, unknown>> {
    if (action.kind === 'card_block') {
      return { ...(await this.store.blockCard(uid, (action.params as unknown as CardBlockParams).cardId)) };
    }
    if (action.kind === 'travel_notice') {
      const t = action.params as unknown as TravelParams;
      return { ...(await this.store.applyTravelNotice(uid, t)) };
    }
    if (action.kind === 'deposit') {
      const d = action.params as unknown as DepositParams;
      return {
        ...(await this.store.applyTransfer(uid, {
          fromAccountId: d.fromAccountId,
          toAccountId: d.toAccountId,
          amount: d.amount,
          description: d.fromAccountId ? 'Transferencia entre cuentas propias' : 'Depósito',
          category: 'transferencia',
        })),
      };
    }
    const s = action.params as unknown as PaymentParams;
    const provider = (await ProviderCatalog.for(this.store).get(s.providerId, 'service'))!;
    return {
      ...(await this.store.applyTransfer(uid, {
        fromAccountId: s.fromAccountId,
        amount: s.amount,
        description: `Pago ${provider.name} - contrato ${s.contractNumber}`,
        category: 'servicios',
      })),
    };
  }
}
