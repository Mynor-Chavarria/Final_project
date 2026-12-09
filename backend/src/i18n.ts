import type { AccountType } from './types.js';

/** Idiomas que soporta la app (Configuración → Idioma). */
export type Locale = 'es' | 'en';

export const DEFAULT_LOCALE: Locale = 'es';

/** Acepta "es", "en", "en-US", "es_GT"...; cualquier otro idioma usa el predeterminado. */
export function normalizeLocale(value?: string | null): Locale {
  const language = (value ?? '').toLowerCase().split(/[-_]/)[0];
  return language === 'en' ? 'en' : DEFAULT_LOCALE;
}

/** Nombre del idioma tal como se le indica al modelo. */
export const LANGUAGE_NAMES: Record<Locale, string> = {
  es: 'español',
  en: 'inglés (English)',
};

const ACCOUNT_NAMES: Record<Locale, Record<AccountType, string>> = {
  es: { monetaria: 'Cuenta Monetaria', ahorro: 'Cuenta de Ahorro', credito: 'Tarjeta de Crédito' },
  en: { monetaria: 'Checking account', ahorro: 'Savings account', credito: 'Credit card' },
};

export const accountLabel = (type: AccountType, locale: Locale) => ACCOUNT_NAMES[locale][type];

export const money = (amount: number, locale: Locale) =>
  `Q${amount.toLocaleString(locale === 'en' ? 'en-US' : 'es-GT', { minimumFractionDigits: 2 })}`;

/** Textos que el backend genera por su cuenta (no el modelo) y que ve el usuario en la app. */
export const texts = {
  es: {
    noReply: 'No pude generar una respuesta, intenta de nuevo.',
    maxSteps: 'No pude completar la solicitud, intenta ser más específico.',
    busy: 'El asistente tiene mucha demanda en este momento. Inténtalo de nuevo en unos segundos.',
    travelNotice: (country: string, from: string, to: string, last4: string) =>
      `Aviso de viaje a ${country} del ${from} al ${to} para la tarjeta terminada en ${last4}`,
    cardBlock: (brand: string, last4: string) => `Bloquear la tarjeta ${brand} terminada en ${last4}`,
    deposit: (amount: string, account: string) => `Depósito de ${amount} a ${account}`,
    transfer: (amount: string, from: string, to: string) => `Transferir ${amount} de ${from} a ${to}`,
    servicePayment: (amount: string, provider: string, contract: string, from: string) =>
      `Pagar ${amount} a ${provider}, contrato ${contract}, desde ${from}`,
  },
  en: {
    noReply: 'I could not generate a reply, please try again.',
    maxSteps: 'I could not complete the request, please be more specific.',
    busy: 'The assistant is very busy right now. Please try again in a few seconds.',
    travelNotice: (country: string, from: string, to: string, last4: string) =>
      `Travel notice to ${country} from ${from} to ${to} for the card ending in ${last4}`,
    cardBlock: (brand: string, last4: string) => `Block the ${brand} card ending in ${last4}`,
    deposit: (amount: string, account: string) => `Deposit of ${amount} to ${account}`,
    transfer: (amount: string, from: string, to: string) => `Transfer ${amount} from ${from} to ${to}`,
    servicePayment: (amount: string, provider: string, contract: string, from: string) =>
      `Pay ${amount} to ${provider}, contract ${contract}, from ${from}`,
  },
} satisfies Record<Locale, unknown>;
