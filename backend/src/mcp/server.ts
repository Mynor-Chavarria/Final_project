import { McpServer } from '@modelcontextprotocol/sdk/server/mcp.js';
import { z } from 'zod';
import { ActionService } from '../domain/actions.js';
import { ProviderCatalog } from '../domain/provider-catalog.js';
import { accountLabel, DEFAULT_LOCALE, type Locale } from '../i18n.js';
import type { Store } from '../store/store.js';
import { cardTypeOf, DomainError, type ActionKind, type PendingAction } from '../types.js';

export interface McpContext {
  store: Store;
  /** El uid lo fija el backend a partir del token; el LLM nunca lo ve ni lo envía. */
  uid: string;
  /** Acciones preparadas durante esta sesión (para devolverlas a la app). */
  onPrepared?: (action: PendingAction) => void;
  /** Si el agente ya audita cada paso (tool_result), no se duplica `tool_called`. */
  traced?: boolean;
  /** Idioma del usuario: los resúmenes de las acciones preparadas se generan en él. */
  locale?: Locale;
}

export const READ_TOOLS = [
  'get_accounts',
  'get_movements',
  'list_cards',
  'get_card_movements',
  'list_service_providers',
] as const;
export const PREPARE_TOOLS = [
  'prepare_travel_notice',
  'prepare_deposit',
  'prepare_service_payment',
  'prepare_card_block',
] as const;

const json = (data: unknown) => ({ content: [{ type: 'text' as const, text: JSON.stringify(data) }] });
const fail = (message: string) => ({ isError: true, content: [{ type: 'text' as const, text: message }] });

const date = z.string().regex(/^\d{4}-\d{2}-\d{2}$/, 'Formato AAAA-MM-DD');

/**
 * Servidor MCP bancario. Solo expone lectura y preparación; ninguna tool ejecuta
 * movimientos de dinero: la ejecución exige aprobación del usuario fuera del LLM.
 */
export function createBankingMcpServer({ store, uid, onPrepared, traced, locale }: McpContext) {
  const actions = new ActionService(store);
  const server = new McpServer({ name: 'banca-mcp', version: '1.0.0' });

  const run = (tool: string, params: Record<string, unknown>, fn: () => Promise<unknown>) =>
    (async () => {
      if (!traced) await store.appendAudit(uid, { actor: 'agent', event: 'tool_called', tool, params });
      try {
        return json(await fn());
      } catch (error) {
        if (error instanceof DomainError) return fail(error.message);
        throw error;
      }
    })();

  const prepare = (tool: string, kind: ActionKind, params: Record<string, unknown>) =>
    run(tool, params, async () => {
      const action = await actions.prepare(uid, kind, params, locale);
      onPrepared?.(action);
      return {
        actionId: action.id,
        summary: action.summary,
        status: 'pending_user_approval',
        note: 'Aún NO se ejecutó. El usuario debe confirmar con biometría en la app.',
      };
    });

  server.registerTool(
    'get_accounts',
    {
      description:
        'Lista las cuentas del usuario con saldo disponible (GTQ). Si el usuario pide un tipo concreto (monetaria o ahorro), usa `type` para devolver solo ese tipo.',
      inputSchema: { type: z.enum(['monetaria', 'ahorro']).optional().describe('Filtra por tipo de cuenta') },
    },
    ({ type: accountType }) =>
      run('get_accounts', { type: accountType }, async () =>
        (await store.listAccounts(uid))
          .filter((a) => !accountType || a.type === accountType)
          .map(({ id, type, number, balance, status }) => ({
            id,
            // El nombre se entrega en el idioma del usuario para que el agente no mezcle idiomas.
            name: accountLabel(type, locale ?? DEFAULT_LOCALE),
            type,
            number,
            balance,
            status,
          })),
      ),
  );

  server.registerTool(
    'get_movements',
    {
      description: 'Últimos movimientos de una cuenta.',
      inputSchema: { accountId: z.string(), limit: z.number().int().min(1).max(50).default(10) },
    },
    ({ accountId, limit }) =>
      run('get_movements', { accountId, limit }, async () => {
        if (!(await store.getAccount(uid, accountId))) throw new DomainError('Cuenta no encontrada', 404);
        return store.listMovements(uid, accountId, limit);
      }),
  );

  server.registerTool(
    'get_card_movements',
    {
      description: 'Últimos movimientos (consumos) de una tarjeta de crédito. Usa el id de list_cards.',
      inputSchema: { cardId: z.string(), limit: z.number().int().min(1).max(50).default(10) },
    },
    ({ cardId, limit }) =>
      run('get_card_movements', { cardId, limit }, async () => {
        if (!(await store.getCard(uid, cardId))) throw new DomainError('Tarjeta no encontrada', 404);
        return store.listCardMovements(uid, cardId, limit);
      }),
  );

  server.registerTool(
    'list_cards',
    {
      description:
        'Lista las tarjetas del usuario con su tipo (credit/debit), su estado (active/blocked) y si tienen uso internacional habilitado. Las de crédito incluyen saldo disponible y límite. Si el usuario pide un tipo concreto (crédito o débito), usa `type` para devolver solo ese tipo.',
      inputSchema: { type: z.enum(['credit', 'debit']).optional().describe('Filtra por tipo de tarjeta') },
    },
    ({ type: cardType }) =>
      run('list_cards', { type: cardType }, async () =>
        (await store.listCards(uid))
          .filter((c) => !cardType || cardTypeOf(c) === cardType)
          .map((c) => ({ ...c, type: cardTypeOf(c) })),
      ),
  );

  server.registerTool(
    'list_service_providers',
    { description: 'Catálogo de proveedores de servicios que se pueden pagar (luz, agua, telefonía, internet).' },
    () =>
      run('list_service_providers', {}, async () =>
        (await ProviderCatalog.for(store).list('service')).map(({ id, name, category }) => ({ id, name, category })),
      ),
  );

  server.registerTool(
    'prepare_travel_notice',
    {
      description:
        'Prepara un aviso de viaje para una tarjeta (habilita uso internacional). No se ejecuta hasta que el usuario lo confirme.',
      inputSchema: {
        cardId: z.string(),
        country: z.string().min(2),
        from: date.describe('Fecha de inicio'),
        to: date.describe('Fecha de regreso'),
      },
    },
    (p) => prepare('prepare_travel_notice', 'travel_notice', p),
  );

  server.registerTool(
    'prepare_deposit',
    {
      description:
        'Prepara un depósito o una transferencia entre cuentas propias (si se indica fromAccountId). No se ejecuta hasta que el usuario lo confirme.',
      inputSchema: {
        toAccountId: z.string(),
        amount: z.number().positive(),
        fromAccountId: z.string().optional(),
      },
    },
    (p) => prepare('prepare_deposit', 'deposit', p),
  );

  server.registerTool(
    'prepare_service_payment',
    {
      description: 'Prepara el pago de un servicio. No se ejecuta hasta que el usuario lo confirme.',
      inputSchema: {
        fromAccountId: z.string(),
        providerId: z.string().describe('Id obtenido de list_service_providers'),
        contractNumber: z.string(),
        amount: z.number().positive(),
      },
    },
    (p) => prepare('prepare_service_payment', 'service_payment', p),
  );

  server.registerTool(
    'prepare_card_block',
    {
      description:
        'Prepara el bloqueo de una tarjeta (p. ej. por pérdida o robo). No se ejecuta hasta que el usuario lo confirme. El bloqueo no se puede revertir desde el asistente.',
      inputSchema: { cardId: z.string().describe('Id obtenido de list_cards') },
    },
    (p) => prepare('prepare_card_block', 'card_block', p),
  );

  return server;
}
