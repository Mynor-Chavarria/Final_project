import { createHash } from 'node:crypto';
import type { Store } from '../store/store.js';
import {
  DomainError,
  type DestAccountType,
  type Favorite,
  type TransferDestination,
  type TransferKind,
  type TransferResult,
} from '../types.js';
import { checkAmount } from './actions.js';
import { REUSED_REQUEST } from '../store/memory.js';
import type { BankCatalog } from './banks.js';

interface Base {
  /** Id de idempotencia generado por la app. */
  requestId: string;
  fromAccountId: string;
  amount: number;
  note?: string;
  /** Solo terceros y ACH: guarda el destino para futuras transferencias. */
  saveFavorite?: { alias: string };
}

export type TransferRequest = Base &
  (
    | { kind: 'own'; toAccountId: string }
    | { kind: 'third_party'; accountNumber: string }
    | { kind: 'ach'; bankId: string; accountNumber: string; holderName: string; accountType: DestAccountType }
  );

export interface AccountLookup {
  accountNumber: string;
  holderName: string;
  accountType: DestAccountType;
  currency: string;
}

export interface TransferOutcome extends TransferResult {
  favoriteSaved: boolean;
}

export const digitsOf = (value: string) => value.replace(/\D/g, '');
const cleanText = (value: string) => value.replace(/[\u0000-\u001f\u007f]/g, ' ').replace(/\s+/g, ' ').trim();
const last4 = (n: string) => n.slice(-4);

const MIN_ACCOUNT_DIGITS = 6;
const MAX_ACCOUNT_DIGITS = 20;
/** Las cuentas BAM tienen exactamente 10 dígitos. Las de otros bancos (ACH) varían. */
export const BAM_ACCOUNT_DIGITS = 10;

export class TransferService {
  constructor(
    private store: Store,
    private banks: BankCatalog,
  ) {}

  /** Valida una cuenta BAM de terceros y devuelve el titular para que el usuario lo confirme. */
  async lookup(uid: string, accountNumber: string): Promise<AccountLookup> {
    const number = digitsOf(accountNumber);
    if (number.length !== BAM_ACCOUNT_DIGITS) {
      throw new DomainError(`Las cuentas BAM tienen ${BAM_ACCOUNT_DIGITS} dígitos`);
    }
    const owner = await this.store.findAccountOwner(number);
    if (!owner) throw new DomainError('La cuenta no existe en BAM', 404);
    if (owner.uid === uid) {
      throw new DomainError('Es una de tus cuentas: usa la transferencia entre cuentas propias');
    }
    const account = await this.store.getAccount(owner.uid, owner.accountId);
    // El directorio puede estar desactualizado: el número de la cuenta real debe coincidir.
    if (!account || digitsOf(account.number) !== number) throw new DomainError('La cuenta no existe en BAM', 404);
    if (account.status !== 'active') throw new DomainError('La cuenta destino no está activa');
    return {
      accountNumber: number,
      holderName: account.holderName,
      accountType: account.type === 'ahorro' ? 'ahorro' : 'monetaria',
      currency: account.currency,
    };
  }

  async execute(uid: string, req: TransferRequest): Promise<TransferOutcome> {
    try {
      return await this.run(uid, req);
    } catch (error) {
      if (error instanceof DomainError) {
        await this.store.appendAudit(uid, {
          actor: 'user',
          event: 'transfer_failed',
          tool: req.kind,
          params: { requestId: req.requestId, amount: req.amount, fromAccountId: req.fromAccountId },
          outcome: error.message,
        });
      }
      throw error;
    }
  }

  private async run(uid: string, req: TransferRequest): Promise<TransferOutcome> {
    // Un reintento se responde con el resultado original ANTES de validar saldo u otras reglas:
    // la transferencia ya se hizo y esas validaciones ya no aplican.
    const fingerprint = fingerprintOf(req);
    const previous = await this.store.getTransfer(uid, req.requestId);
    if (previous) {
      if (previous.fingerprint !== fingerprint) throw new DomainError(REUSED_REQUEST, 409);
      return { ...previous.result, duplicate: true, favoriteSaved: false };
    }

    checkAmount(req.amount);
    if (Math.abs(req.amount * 100 - Math.round(req.amount * 100)) > 1e-6) {
      throw new DomainError('El monto admite máximo dos decimales');
    }

    const from = await this.store.getAccount(uid, req.fromAccountId);
    if (!from) throw new DomainError('Cuenta origen no encontrada', 404);
    if (from.status !== 'active') throw new DomainError('La cuenta origen no está activa');
    if (from.type === 'credito') throw new DomainError('No se puede transferir desde una tarjeta de crédito');
    if (from.balance < req.amount) throw new DomainError('Saldo insuficiente');

    const note = req.note ? cleanText(req.note).slice(0, 80) : '';
    const withNote = (text: string) => (note ? `${text} - ${note}` : text);

    let to: TransferDestination;
    let description: string;
    let toDescription: string | undefined;
    let favorite: Omit<Favorite, 'id' | 'alias' | 'createdAt'> | undefined;

    if (req.kind === 'own') {
      if (req.toAccountId === req.fromAccountId) throw new DomainError('Las cuentas deben ser distintas');
      const dest = await this.store.getAccount(uid, req.toAccountId);
      if (!dest) throw new DomainError('Cuenta destino no encontrada', 404);
      if (dest.status !== 'active') throw new DomainError('La cuenta destino no está activa');
      to = { type: 'own', accountId: dest.id };
      description = withNote('Transferencia entre cuentas propias');
    } else if (req.kind === 'third_party') {
      const found = await this.lookup(uid, req.accountNumber);
      const owner = (await this.store.findAccountOwner(found.accountNumber))!;
      to = { type: 'third_party', uid: owner.uid, accountId: owner.accountId };
      description = withNote(`Transferencia a ${found.holderName || 'cuenta BAM'}`);
      toDescription = withNote(`Transferencia recibida de ${from.holderName || 'cliente BAM'}`);
      favorite = {
        kind: 'third_party',
        accountNumber: found.accountNumber,
        holderName: found.holderName,
        accountType: found.accountType,
        currency: found.currency,
      };
    } else {
      const number = digitsOf(req.accountNumber);
      if (number.length < MIN_ACCOUNT_DIGITS || number.length > MAX_ACCOUNT_DIGITS) {
        throw new DomainError('Número de cuenta inválido');
      }
      const bank = await this.banks.get(req.bankId);
      if (!bank) throw new DomainError('Banco no disponible', 404);
      const holderName = cleanText(req.holderName);
      if (holderName.length < 3) throw new DomainError('Indica el nombre del titular');
      to = {
        type: 'ach',
        bankId: bank.id,
        bankName: bank.name,
        accountNumber: number,
        holderName,
        accountType: req.accountType,
      };
      description = withNote(`ACH a ${bank.name} - ${holderName} (****${last4(number)})`);
      favorite = {
        kind: 'ach',
        accountNumber: number,
        holderName,
        accountType: req.accountType,
        currency: from.currency,
        bankId: bank.id,
        bankName: bank.name,
      };
    }

    const result = await this.store.executeTransfer(uid, {
      requestId: req.requestId,
      kind: req.kind,
      fingerprint,
      fromAccountId: from.id,
      amount: req.amount,
      description,
      toDescription,
      to,
    });

    if (result.duplicate) return { ...result, favoriteSaved: false };

    await this.store.appendAudit(uid, {
      actor: 'user',
      event: 'transfer_executed',
      tool: req.kind,
      params: {
        transferId: result.transferId,
        amount: req.amount,
        fromAccountId: from.id,
        // Los números de cuentas externas se enmascaran en la auditoría.
        destination: to.type === 'own' ? to.accountId : to.type === 'ach' ? `${to.bankName} ****${last4(to.accountNumber)}` : 'BAM tercero',
      },
      outcome: 'ok',
    });

    return { ...result, favoriteSaved: await this.maybeSaveFavorite(uid, req, favorite) };
  }

  private async maybeSaveFavorite(
    uid: string,
    req: TransferRequest,
    favorite: Omit<Favorite, 'id' | 'alias' | 'createdAt'> | undefined,
  ) {
    const alias = req.saveFavorite ? cleanText(req.saveFavorite.alias).slice(0, 40) : '';
    if (!favorite || !alias) return false;
    try {
      await this.store.saveFavorite(uid, {
        ...favorite,
        id: favoriteId(favorite.kind, favorite.bankId, favorite.accountNumber),
        alias,
        createdAt: new Date().toISOString(),
      });
      return true;
    } catch (error) {
      // La transferencia ya se ejecutó: un fallo al guardar el favorito no debe reportarse como error.
      console.warn('No se pudo guardar el favorito:', error);
      return false;
    }
  }
}

export const favoriteId = (kind: TransferKind, bankId: string | undefined, accountNumber: string) =>
  `${kind}-${bankId ?? 'bam'}-${digitsOf(accountNumber)}`;

const fingerprintOf = (req: TransferRequest) => {
  const destination =
    req.kind === 'own' ? req.toAccountId : req.kind === 'third_party' ? digitsOf(req.accountNumber) : `${req.bankId}:${digitsOf(req.accountNumber)}`;
  return createHash('sha256').update(`${req.kind}|${req.fromAccountId}|${req.amount}|${destination}`).digest('hex');
};
