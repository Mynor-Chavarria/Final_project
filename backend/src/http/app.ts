import express, { type NextFunction, type Request, type Response } from 'express';
import { getAuth } from 'firebase-admin/auth';
import { z } from 'zod';
import { runAgent } from '../agent/agent.js';
import { groupTraces } from '../agent/trace.js';
import type { LlmClient } from '../agent/llm.js';
import { ActionService } from '../domain/actions.js';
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
});

type AuthedRequest = Request & { uid: string };

export function createApp(deps: { store: Store; llm?: LlmClient; authenticate: Authenticator }) {
  const { store, llm, authenticate } = deps;
  const actions = new ActionService(store);
  const app = express();
  app.use(express.json({ limit: '64kb' }));

  app.get('/health', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.use(async (req, res, next) => {
    const header = req.header('authorization') ?? '';
    const token = header.startsWith('Bearer ') ? header.slice(7) : '';
    if (!token) return void res.status(401).json({ error: 'Falta el token de autenticación' });
    try {
      (req as AuthedRequest).uid = await authenticate(token);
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
      res.json(await runAgent({ llm, store, uid: uidOf(req), message: body.message, history: body.history }));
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
