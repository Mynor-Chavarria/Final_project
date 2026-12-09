import { readdirSync, readFileSync, statSync } from 'node:fs';
import { join } from 'node:path';
import { describe, expect, it } from 'vitest';

const SRC = join(import.meta.dirname, '..', 'src');

const filesIn = (dir: string): string[] =>
  readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? filesIn(path) : path.endsWith('.ts') ? [path] : [];
  });

const importsOf = (file: string) =>
  [...readFileSync(file, 'utf8').matchAll(/(?:import|export)[^'"]*?from\s+['"]([^'"]+)['"]|import\s+['"]([^'"]+)['"]/g)].map(
    (m) => m[1] ?? m[2]!,
  );

/** Módulos de IA: el SDK del modelo y todo lo que hay en src/agent. */
const isAi = (specifier: string) =>
  /@google\/genai|openai|anthropic/.test(specifier) || /(^|\/)agent\//.test(specifier);

describe('arquitectura: la IA vive solo en el agente (.specs/CONSTITUTION.md, principio 1)', () => {
  for (const layer of ['mcp', 'domain', 'store']) {
    it(`src/${layer} no importa el agente ni ningún SDK de IA`, () => {
      const files = filesIn(join(SRC, layer));
      expect(files.length).toBeGreaterThan(0);

      const offenders = files.flatMap((file) =>
        importsOf(file)
          .filter(isAi)
          .map((specifier) => `${file.replace(SRC, 'src')} → ${specifier}`),
      );
      expect(offenders).toEqual([]);
    });
  }

  it('el agente sí usa el MCP y el SDK del modelo está aislado en gemini.ts', () => {
    expect(importsOf(join(SRC, 'agent', 'agent.ts'))).toContain('../mcp/server.js');

    const withSdk = filesIn(SRC).filter((file) => importsOf(file).some((s) => /@google\/genai/.test(s)));
    expect(withSdk.map((f) => f.replace(SRC, 'src'))).toEqual(['/agent/gemini.ts'].map((f) => `src${f}`));
  });
});
