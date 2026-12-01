import { createHash } from 'node:crypto';
import { REUSED_REQUEST } from '../store/memory.js';
import type { Store } from '../store/store.js';
import {
  DomainError,
  type PaymentFavorite,
  type PaymentKind,
  type ProviderKind,
  type TransferResult,
} from '../types.js';
import { checkAmount } from './actions.js';
import type { ProviderCatalog } from './provider-catalog.js';

export interface PaymentRequest {
  /** Id de idempotencia generado por la app. */
  requestId: string;
  kind: PaymentKind;
  fromAccountId: string;
  providerId: string;
  /** Número de contrato o contador (servicios) o de teléfono (recargas). */
  reference: string;
  amount: number;
  /** Guarda el servicio o teléfono como favorito para pagos futuros. */
  saveFavorite?: { alias: string };
}

export interface PaymentOutcome extends TransferResult {
  favoriteSaved: boolean;
}

/** Montos permitidos para una recarga móvil. */
export const MIN_RECHARGE = 5;
export const MAX_RECHARGE = 500;
/** Los teléfonos de Guatemala tienen 8 dígitos. */
export const PHONE_DIGITS = 8;

const PROVIDER_KIND: Record<PaymentKind, ProviderKind> = { service_payment: 'service', recharge: 'recharge' };
const digitsOf = (v: string) => v.replace(/\D/g, '');
const q = (n: number) => `Q${n.toLocaleString('es-GT', { minimumFractionDigits: 2 })}`;

/** "502 5551 2345" y "+502-55512345" se normalizan a "55512345". */
export function normalizePhone(value: string): string {
  const digits = digitsOf(value);
  return digits.length === PHONE_DIGITS + 3 && digits.startsWith('502') ? digits.slice(3) : digits;
}

export const paymentFavoriteId = (kind: PaymentKind, providerId: string, reference: string) =>
  `${kind}-${providerId}-${reference}`;

export class PaymentService {
  constructor(
    private store: Store,
    private catalog: ProviderCatalog,
  ) {}

  providers(kind: PaymentKind) {
    return this.catalog.list(PROVIDER_KIND[kind]);
  }

  async execute(uid: string, req: PaymentRequest): Promise<PaymentOutcome> {
    try {
      return await this.run(uid, req);
    } catch (error) {
      if (error instanceof DomainError) {
        await this.store.appendAudit(uid, {
          actor: 'user',
          event: 'payment_failed',
          tool: req.kind,
          params: { requestId: req.requestId, amount: req.amount, providerId: req.providerId },
          outcome: error.message,
        });
      }
      throw error;
    }
  }

  private async run(uid: string, req: PaymentRequest): Promise<PaymentOutcome> {
    const reference = req.kind === 'recharge' ? normalizePhone(req.reference) : req.reference.trim();
    const fingerprint = createHash('sha256')
      .update(`${req.kind}|${req.fromAccountId}|${req.amount}|${req.providerId}:${reference}`)
      .digest('hex');

    // Un reintento se responde con el resultado original antes de validar saldo u otras reglas.
    const previous = await this.store.getTransfer(uid, req.requestId);
    if (previous) {
      if (previous.fingerprint !== fingerprint) throw new DomainError(REUSED_REQUEST, 409);
      return { ...previous.result, duplicate: true, favoriteSaved: false };
    }

    checkAmount(req.amount);
    if (Math.abs(req.amount * 100 - Math.round(req.amount * 100)) > 1e-6) {
      throw new DomainError('El monto admite máximo dos decimales');
    }
    if (req.kind === 'recharge') {
      if (reference.length !== PHONE_DIGITS) throw new DomainError(`El teléfono debe tener ${PHONE_DIGITS} dígitos`);
      if (req.amount < MIN_RECHARGE || req.amount > MAX_RECHARGE) {
        throw new DomainError(`La recarga debe estar entre ${q(MIN_RECHARGE)} y ${q(MAX_RECHARGE)}`);
      }
    } else if (!/^[A-Za-z0-9-]{3,30}$/.test(reference)) {
      throw new DomainError('Número de contrato o contador inválido');
    }

    const provider = await this.catalog.get(req.providerId, PROVIDER_KIND[req.kind]);
    if (!provider) throw new DomainError('Servicio no disponible', 404);

    const from = await this.store.getAccount(uid, req.fromAccountId);
    if (!from) throw new DomainError('Cuenta origen no encontrada', 404);
    if (from.status !== 'active') throw new DomainError('La cuenta origen no está activa');
    if (from.type === 'credito') throw new DomainError('Paga desde una cuenta monetaria o de ahorro');
    if (from.balance < req.amount) throw new DomainError('Saldo insuficiente');

    const isRecharge = req.kind === 'recharge';
    const result = await this.store.executeTransfer(uid, {
      requestId: req.requestId,
      kind: req.kind,
      fingerprint,
      fromAccountId: from.id,
      amount: req.amount,
      description: isRecharge
        ? `Recarga ${provider.name} - ${reference}`
        : `Pago ${provider.name} - contrato ${reference}`,
      category: isRecharge ? 'recargas' : 'servicios',
      to: { type: 'service', providerId: provider.id, providerName: provider.name, reference },
    });

    if (result.duplicate) return { ...result, favoriteSaved: false };

    await this.store.appendAudit(uid, {
      actor: 'user',
      event: 'payment_executed',
      tool: req.kind,
      params: {
        transferId: result.transferId,
        amount: req.amount,
        fromAccountId: from.id,
        // El número completo no se guarda en la auditoría.
        destination: `${provider.name} ****${reference.slice(-4)}`,
      },
      outcome: 'ok',
    });

    return { ...result, favoriteSaved: await this.maybeSaveFavorite(uid, req, provider.id, provider.name, reference) };
  }

  private async maybeSaveFavorite(uid: string, req: PaymentRequest, providerId: string, providerName: string, reference: string) {
    const alias = req.saveFavorite ? req.saveFavorite.alias.replace(/\s+/g, ' ').trim().slice(0, 40) : '';
    if (!alias) return false;
    try {
      const favorite: PaymentFavorite = {
        id: paymentFavoriteId(req.kind, providerId, reference),
        kind: req.kind,
        alias,
        providerId,
        providerName,
        reference,
        createdAt: new Date().toISOString(),
      };
      await this.store.savePaymentFavorite(uid, favorite);
      return true;
    } catch (error) {
      // El pago ya se ejecutó: un fallo al guardar el favorito no debe reportarse como error.
      console.warn('No se pudo guardar el favorito de pago:', error);
      return false;
    }
  }
}
