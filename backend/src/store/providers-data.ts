import type { ServiceProvider } from '../types.js';

/**
 * Servicios que se pueden pagar y operadores a los que se puede recargar. Se publican en la colección
 * `serviceProviders` con `npm run seed:providers`; después se administran desde la base de datos.
 */
export const seedProviders: ServiceProvider[] = [
  { id: 'eegsa', name: 'EEGSA (Energía eléctrica)', category: 'energia', kinds: ['service'], active: true, order: 1 },
  { id: 'empagua', name: 'EMPAGUA (Agua potable)', category: 'agua', kinds: ['service'], active: true, order: 2 },
  { id: 'tigo', name: 'Tigo', category: 'telefonia', kinds: ['service', 'recharge'], active: true, order: 3 },
  { id: 'claro', name: 'Claro', category: 'telefonia', kinds: ['service', 'recharge'], active: true, order: 4 },
  { id: 'telgua', name: 'Telgua (Internet y cable)', category: 'internet', kinds: ['service'], active: true, order: 5 },
  { id: 'cable-color', name: 'Cable Color', category: 'internet', kinds: ['service'], active: true, order: 6 },
];
