import express, { type NextFunction, type Request, type Response } from 'express';
import { getAuth } from 'firebase-admin/auth';
import { z } from 'zod';
import { runAgent } from '../agent/agent.js';
import { groupTraces } from '../agent/trace.js';
import type { LlmClient } from '../agent/llm.js';
import { ActionService } from '../domain/actions.js';
import { BankCatalog } from '../domain/banks.js';
import { PaymentService, type PaymentRequest } from '../domain/payments.js';
import { ProviderCatalog } from '../domain/provider-catalog.js';
import { normalizeLocale } from '../i18n.js';
import { TransferService, type TransferRequest } from '../domain/transfers.js';
import type { Store } from '../store/store.js';
import { DomainError } from '../types.js';

export type Authenticator = (token: string) => Promise<string>;

export const firebaseAuthenticator: Authenticator = async (token) => (await getAuth().verifyIdToken(token)).uid;

/** Solo desarrollo: acepta "dev:<uid>". */
export const devAuthenticator =
  (fallback?: Authenticator): Authenticator =>
  async (token) => {
    if (token.startsWith('dev:') && token.length > 4) return token.slice(4);
    if (!fallback) throw new DomainError('Token inválido', 401);
    return fallback(token);
  };

const chatBody = z.object({
  message: z.string().trim().min(1).max(2000),
  history: z
    .array(z.object({ role: z.enum(['user', 'assistant']), text: z.string().max(4000) }))
    .max(20)
    .optional(),
  /** Idioma elegido en la app ("es", "en", "en-US"...). Si falta o no se soporta, español. */
  locale: z.string().max(10).optional(),
});

const accountNumber = z.string().regex(/^[\d\s-]{6,30}$/);
const transferBase = {
  requestId: z.string().regex(/^[A-Za-z0-9-]{8,64}$/),
  fromAccountId: z.string().min(1).max(40),
  amount: z.number().positive(),
  note: z.string().max(200).optional(),
  saveFavorite: z.object({ alias: z.string().trim().min(1).max(40) }).optional(),
};
const transferBody = z.discriminatedUnion('kind', [
  z.object({ ...transferBase, kind: z.literal('own'), toAccountId: z.string().min(1).max(40) }),
  z.object({ ...transferBase, kind: z.literal('third_party'), accountNumber }),
  z.object({
    ...transferBase,
    kind: z.literal('ach'),
    bankId: z.string().min(1).max(40),
    accountNumber,
    holderName: z.string().min(3).max(80),
    accountType: z.enum(['monetaria', 'ahorro']),
  }),
]);

type AuthedRequest = Request & { uid: string };

const paymentKind = z.enum(['service_payment', 'recharge']);
const paymentBody = z.object({
  requestId: z.string().regex(/^[A-Za-z0-9-]{8,64}$/),
  kind: paymentKind,
  fromAccountId: z.string().min(1).max(40),
  providerId: z.string().min(1).max(40),
  reference: z.string().trim().min(3).max(30),
  amount: z.number().positive(),
  saveFavorite: z.object({ alias: z.string().trim().min(1).max(40) }).optional(),
});

const DIRECTORY_SYNC_MS = 10 * 60_000;
const LOOKUPS_PER_MINUTE = 20;

export function createApp(deps: { store: Store; llm?: LlmClient; authenticate: Authenticator }) {
  const { store, llm, authenticate } = deps;
  const actions = new ActionService(store);
  const banks = new BankCatalog(store);
  const transfers = new TransferService(store, banks);
  const providerCatalog = ProviderCatalog.for(store);
  const payments = new PaymentService(store, providerCatalog);
  const app = express();
  const lastDirectorySync = new Map<string, number>();
  const lookups = new Map<string, number[]>();
  app.use(express.json({ limit: '64kb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.use(async (req, res, next) => {
    const header = req.header('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) return void res.status(401).json({ error: 'Falta el token de autenticación' });
    try {
      const uid = await authenticate(token);
      (req as AuthedRequest).uid = uid;
      // Publica las cuentas del usuario para que otros puedan transferirle (sin bloquear la petición).
      if (Date.now() - (lastDirectorySync.get(uid) ?? 0) > DIRECTORY_SYNC_MS) {
        lastDirectorySync.set(uid, Date.now());
        store.syncDirectory(uid).catch((error) => {
          lastDirectorySync.delete(uid);
          console.warn('No se pudo sincronizar el directorio de cuentas:', error);
        });
      }
      next();
    } catch {
      res.status(401).json({ error: 'Token inválido o expirado' });
    }
  });

  const uidOf = (req: Request) => (req as AuthedRequest).uid;
  const wrap =
    (fn: (req: Request, res: Response) => Promise<void>) => (req: Request, res: Response, next: NextFunction) =>
      fn(req, res).catch(next);

  app.post(
    '/chat',
    wrap(async (req, res) => {
      const body = chatBody.parse(req.body);
      if (!llm) throw new DomainError('El asistente no está configurado (falta GEMINI_API_KEY)', 503);
      res.json(
        await runAgent({
          llm,
          store,
          uid: uidOf(req),
          message: body.message,
          history: body.history,
          locale: normalizeLocale(body.locale),
        }),
      );
    }),
  );

  app.get(
    '/actions/pending',
    wrap(async (req, res) => {
      const now = Date.now();
      const pending = await store.listPendingActions(uidOf(req));
      res.json(pending.filter((a) => Date.parse(a.expiresAt) > now));
    }),
  );

  app.post(
    '/actions/:id/approve',
    wrap(async (req, res) => {
      res.json(await actions.approve(uidOf(req), String(req.params.id)));
    }),
  );

  app.post(
    '/actions/:id/reject',
    wrap(async (req, res) => {
      res.json(await actions.reject(uidOf(req), String(req.params.id)));
    }),
  );

  app.get(
    '/audit',
    wrap(async (req, res) => {
      res.json(await store.listAudit(uidOf(req), 50));
    }),
  );

  app.get(
    '/banks',
    wrap(async (_req, res) => {
      res.json((await banks.list()).map(({ id, name, code }) => ({ id, name, code })));
    }),
  );

  app.get(
    '/favorites',
    wrap(async (req, res) => {
      res.json(await store.listFavorites(uidOf(req)));
    }),
  );

  app.delete(
    '/favorites/:id',
    wrap(async (req, res) => {
      if (!(await store.deleteFavorite(uidOf(req), String(req.params.id)))) {
        throw new DomainError('Favorito no encontrado', 404);
      }
      res.json({ deleted: true });
    }),
  );

  app.get(
    '/transfers/lookup',
    wrap(async (req, res) => {
      const uid = uidOf(req);
      // Limita las consultas para que no sirvan para enumerar cuentas.
      const recent = (lookups.get(uid) ?? []).filter((t) => Date.now() - t < 60_000);
      if (recent.length >= LOOKUPS_PER_MINUTE) throw new DomainError('Demasiadas consultas, intenta en un minuto', 429);
      lookups.set(uid, [...recent, Date.now()]);
      res.json(await transfers.lookup(uid, String(req.query.accountNumber ?? '')));
    }),
  );

  app.post(
    '/transfers',
    wrap(async (req, res) => {
      res.json(await transfers.execute(uidOf(req), transferBody.parse(req.body) as TransferRequest));
    }),
  );

  // Pagos de servicios y recargas móviles.
  app.get(
    '/payments/providers',
    wrap(async (req, res) => {
      const kind = paymentKind.parse(req.query.kind);
      res.json((await payments.providers(kind)).map(({ id, name, category }) => ({ id, name, category })));
    }),
  );

  app.get(
    '/payments/favorites',
    wrap(async (req, res) => {
      const kind = req.query.kind === undefined ? undefined : paymentKind.parse(req.query.kind);
      const all = await store.listPaymentFavorites(uidOf(req));
      res.json(kind ? all.filter((f) => f.kind === kind) : all);
    }),
  );

  app.delete(
    '/payments/favorites/:id',
    wrap(async (req, res) => {
      if (!(await store.deletePaymentFavorite(uidOf(req), String(req.params.id)))) {
        throw new DomainError('Favorito no encontrado', 404);
      }
      res.json({ deleted: true });
    }),
  );

  app.post(
    '/payments',
    wrap(async (req, res) => {
      res.json(await payments.execute(uidOf(req), paymentBody.parse(req.body) as PaymentRequest));
    }),
  );

  // Conversaciones con el agente, cada una con todos sus pasos (más recientes primero).
  app.get(
    '/audit/traces',
    wrap(async (req, res) => {
      const limit = Math.min(Math.max(Number(req.query.limit) || 10, 1), 50);
      res.json(groupTraces(await store.listAudit(uidOf(req), 500)).slice(0, limit));
    }),
  );

  app.use((error: unknown, _req: Request, res: Response, _next: NextFunction) => {
    if (error instanceof DomainError) return void res.status(error.status).json({ error: error.message });
    if (error instanceof z.ZodError) return void res.status(400).json({ error: 'Solicitud inválida' });
    console.error(error);
    res.status(500).json({ error: 'Error interno del servidor' });
  });

  return app;
}
