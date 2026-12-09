export interface LlmPart {
  text?: string;
  functionCall?: { name: string; args?: Record<string, unknown> };
  functionResponse?: { name: string; response: Record<string, unknown> };
  [extra: string]: unknown;
}

export interface LlmMessage {
  role: 'user' | 'model';
  parts: LlmPart[];
}

export interface LlmTool {
  name: string;
  description: string;
  parameters: Record<string, unknown>;
}

export interface LlmAttempt {
  model: string;
  ok: boolean;
  ms: number;
  status?: number;
  error?: string;
}

export interface LlmClient {
  generate(input: {
    system: string;
    messages: LlmMessage[];
    tools: LlmTool[];
    /** Se invoca por cada intento (incluye reintentos y modelos de respaldo). */
    onAttempt?: (attempt: LlmAttempt) => void;
  }): Promise<LlmPart[]>;
}

/**
 * El proveedor de IA no pudo responder (saturado, sin cuota o sin conexión) tras probar todas sus alternativas.
 * Es un fallo transitorio: el usuario puede reintentar en unos segundos.
 */
export class LlmUnavailableError extends Error {
  constructor(
    message: string,
    readonly cause?: unknown,
  ) {
    super(message);
    this.name = 'LlmUnavailableError';
  }
}
