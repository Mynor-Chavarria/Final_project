export interface ServiceProvider {
  id: string;
  name: string;
  category: 'energia' | 'agua' | 'telefonia' | 'internet' | 'otros';
}

export const serviceProviders: ServiceProvider[] = [
  { id: 'eegsa', name: 'EEGSA (Energía eléctrica)', category: 'energia' },
  { id: 'empagua', name: 'EMPAGUA (Agua potable)', category: 'agua' },
  { id: 'tigo', name: 'Tigo', category: 'telefonia' },
  { id: 'claro', name: 'Claro', category: 'telefonia' },
  { id: 'telgua', name: 'Telgua (Internet y cable)', category: 'internet' },
  { id: 'cable-color', name: 'Cable Color', category: 'internet' },
];

export const findProvider = (id: string) => serviceProviders.find((p) => p.id === id);
