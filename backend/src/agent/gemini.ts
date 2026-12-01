import { GoogleGenAI } from '@google/genai';
import type { LlmClient, LlmPart } from './llm.js';

// Modelos de respaldo cuando el principal está saturado (503) o limitado (429).
const FALLBACK_MODELS = ['gemini-3.5-flash', 'gemini-3.1-flash-lite'];

const REQUEST_TIMEOUT_MS = 20_000;

export class GeminiClient implements LlmClient {
  private ai: GoogleGenAI;

  constructor(
    apiKey: string,
    private model = 'gemini-2.5-flash',
  ) {
    this.ai = new GoogleGenAI({ apiKey });
  }

  async generate(input: Parameters<LlmClient['generate']>[0]): Promise<LlmPart[]> {
    const models = [this.model, ...FALLBACK_MODELS.filter((m) => m !== this.model)];
    let lastError: unknown;
    for (const model of models) {
      for (let attempt = 0; attempt < 2; attempt++) {
        const started = Date.now();
        try {
          const parts = await this.call(model, input);
          input.onAttempt?.({ model, ok: true, ms: Date.now() - started });
          return parts;
        } catch (e) {
          lastError = e;
          const status = (e as { status?: number }).status;
          input.onAttempt?.({
            model,
            ok: false,
            ms: Date.now() - started,
            status,
            error: String((e as Error).message ?? e).slice(0, 300),
          });
          // Reintenta saturación, límites, errores 5xx y timeouts (sin status); el resto es un error real.
          if (status !== undefined && status !== 429 && status < 500) throw e;
          await new Promise((r) => setTimeout(r, 800 * (attempt + 1)));
        }
      }
    }
    throw lastError;
  }

  private async call(
    model: string,
    { system, messages, tools }: Parameters<LlmClient['generate']>[0],
  ): Promise<LlmPart[]> {
    const response = await this.ai.models.generateContent({
      model,
      // Las partes se reenvían tal cual (incluye thoughtSignature que Gemini exige en tool calls).
      contents: messages as never,
      config: {
        httpOptions: { timeout: REQUEST_TIMEOUT_MS },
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
