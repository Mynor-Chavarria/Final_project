import type { Bank } from '../types.js';

/** Bancos a los que se puede transferir por ACH. Se publican en la colección `banks`. */
export const seedBanks: Bank[] = [
  { id: 'banrural', name: 'Banrural', code: 'BANRURAL', active: true, order: 1 },
  { id: 'bi', name: 'Banco Industrial', code: 'BI', active: true, order: 2 },
  { id: 'gyt', name: 'G&T Continental', code: 'GYT', active: true, order: 3 },
  { id: 'bac', name: 'Banco de América Central - BAC', code: 'BAC', active: true, order: 4 },
  { id: 'promerica', name: 'Prómerica', code: 'PROMERICA', active: true, order: 5 },
];
