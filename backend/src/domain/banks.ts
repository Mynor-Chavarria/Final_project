import type { Store } from '../store/store.js';
import type { Bank } from '../types.js';

/**
 * Catálogo de bancos para transferencias ACH (colección `banks`).
 * Se cachea unos minutos para no leer Firestore en cada formulario; solo expone los bancos activos.
 */
export class BankCatalog {
  private cache?: { at: number; banks: Bank[] };

  constructor(
    private store: Store,
    private ttlMs = 5 * 60_000,
  ) {}

  async list(): Promise<Bank[]> {
    if (!this.cache || Date.now() - this.cache.at > this.ttlMs) {
      const banks = (await this.store.listBanks()).filter((b) => b.active);
      this.cache = { at: Date.now(), banks };
    }
    return this.cache.banks.map((b) => ({ ...b }));
  }

  async get(bankId: string): Promise<Bank | null> {
    return (await this.list()).find((b) => b.id === bankId) ?? null;
  }
}
