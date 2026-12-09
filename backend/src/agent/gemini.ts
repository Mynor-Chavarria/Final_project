import { GoogleGenAI } from '@google/genai';
import { LlmUnavailableError, type LlmClient, type LlmPart } from './llm.js';

/**
 * Modelos de respaldo, en orden. Se eligen de familias distintas: cuando uno está saturado (503) o sin cuota (429),
 * lo normal es que otro responda. Se pueden cambiar con `GEMINI_FALLBACK_MODELS` (separados por comas).
 */
export const DEFAULT_FALLBACK_MODELS = ['gemini-3.5-flash-lite', 'gemini-flash-lite-latest', 'gemini-3-flash-preview', 'gemini-3.5-flash'];

/** Tiempo máximo de una llamada al modelo. */
const REQUEST_TIMEOUT_MS = 20_000;
/** Tiempo máximo para todo el paso (todos los intentos): la app espera la respuesta. */
const TOTAL_BUDGET_MS = 40_000;
/** Con menos tiempo que esto ya no vale la pena intentar otra llamada. */
const MIN_ATTEMPT_MS = 3_000;
const PAUSE_BETWEEN_ROUNDS_MS = 1_500;
const ROUNDS = 2;

interface GeminiModels {
  models: { generateContent(args: Record<string, unknown>): Promise<{ candidates?: { content?: { parts?: unknown[] } }[] }> };
}

export interface GeminiOptions {
  fallbackModels?: string[];
  totalBudgetMs?: number;
  /** Para pruebas. */
  client?: GeminiModels;
  sleep?: (ms: number) => Promise<void>;
}

/** 429 (cuota), 5xx (saturación) y errores sin estado (tiempo agotado, red) se pueden superar con otro modelo. */
const isTransient = (status: number | undefined) => status === undefined || status === 429 || status >= 500;

export class GeminiClient implements LlmClient {
  private ai: GeminiModels;
  private fallbackModels: string[];
  private totalBudgetMs: number;
  private sleep: (ms: number) => Promise<void>;

  constructor(
    apiKey: string,
    private model = 'gemini-2.5-flash',
    options: GeminiOptions = {},
  ) {
    this.ai = options.client ?? (new GoogleGenAI({ apiKey }) as unknown as GeminiModels);
    this.fallbackModels = options.fallbackModels ?? DEFAULT_FALLBACK_MODELS;
    this.totalBudgetMs = options.totalBudgetMs ?? TOTAL_BUDGET_MS;
    this.sleep = options.sleep ?? ((ms) => new Promise((resolve) => setTimeout(resolve, ms)));
  }

  /**
   * Prueba los modelos uno tras otro sin reintentar el que ya falló: si está saturado, insistir solo hace esperar
   * al usuario. Si todos fallan, hace una segunda ronda tras una breve pausa. Todo dentro de un presupuesto de tiempo.
   */
  async generate(input: Parameters<LlmClient['generate']>[0]): Promise<LlmPart[]> {
    const models = [this.model, ...this.fallbackModels.filter((m) => m !== this.model)];
    const deadline = Date.now() + this.totalBudgetMs;
    let lastError: unknown;

    for (let round = 0; round < ROUNDS; round++) {
      for (const model of models) {
        const remaining = deadline - Date.now();
        if (remaining < MIN_ATTEMPT_MS) throw new LlmUnavailableError('Sin tiempo para más intentos', lastError);

        const started = Date.now();
        try {
          const parts = await this.call(model, input, Math.min(REQUEST_TIMEOUT_MS, remaining));
          input.onAttempt?.({ model, ok: true, ms: Date.now() - started });
          return parts;
        } catch (error) {
          lastError = error;
          const status = (error as { status?: number }).status;
          input.onAttempt?.({
            model,
            ok: false,
            ms: Date.now() - started,
            status,
            error: String((error as Error).message ?? error).slice(0, 300),
          });
          // Un error propio de la petición o de la clave (400, 401, 403, 404) no mejora con otro intento.
          if (!isTransient(status)) throw error;
        }
      }
      if (round < ROUNDS - 1) await this.sleep(PAUSE_BETWEEN_ROUNDS_MS);
    }
    throw new LlmUnavailableError('El modelo no está disponible', lastError);
  }

  private async call(
    model: string,
    { system, messages, tools }: Parameters<LlmClient['generate']>[0],
    timeoutMs: number,
  ): Promise<LlmPart[]> {
    const response = await this.ai.models.generateContent({
      model,
      // Las partes se reenvían tal cual (incluye thoughtSignature que Gemini exige en tool calls).
      contents: messages as never,
      config: {
        httpOptions: { timeout: timeoutMs },
        systemInstruction: system,
        temperature: 0.2,
        tools: tools.length
          ? [
              {
                functionDeclarations: tools.map((t) => ({
                  name: t.name,
                  description: t.description,
                  parametersJsonSchema: t.parameters,
                })),
              },
            ]
          : undefined,
      },
    });
    return (response.candidates?.[0]?.content?.parts ?? []) as LlmPart[];
  }
}
