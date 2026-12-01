import type { Store } from '../store/store.js';
import type { ProviderKind, ServiceProvider } from '../types.js';

const catalogs = new WeakMap<Store, ProviderCatalog>();

/**
 * Catálogo de servicios y operadores (colección `serviceProviders`). Lo comparten el asistente y los pagos de la
 * app; se cachea unos minutos y solo expone los proveedores activos.
 */
export class ProviderCatalog {
  private cache?: { at: number; providers: ServiceProvider[] };

  constructor(
    private store: Store,
    private ttlMs = 5 * 60_000,
  ) {}

  /** Una sola instancia (y caché) por almacén: el asistente crea un servidor MCP por conversación. */
  static for(store: Store): ProviderCatalog {
    let catalog = catalogs.get(store);
    if (!catalog) {
      catalog = new ProviderCatalog(store);
      catalogs.set(store, catalog);
    }
    return catalog;
  }

  async list(kind?: ProviderKind): Promise<ServiceProvider[]> {
    if (!this.cache || Date.now() - this.cache.at > this.ttlMs) {
      const providers = (await this.store.listProviders()).filter((p) => p.active);
      this.cache = { at: Date.now(), providers };
    }
    return this.cache.providers.filter((p) => !kind || p.kinds.includes(kind)).map((p) => ({ ...p }));
  }

  async get(providerId: string, kind?: ProviderKind): Promise<ServiceProvider | null> {
    return (await this.list(kind)).find((p) => p.id === providerId) ?? null;
  }
}
