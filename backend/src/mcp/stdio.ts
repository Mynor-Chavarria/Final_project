import 'dotenv/config';
import { StdioServerTransport } from '@modelcontextprotocol/sdk/server/stdio.js';
import { createStore } from '../store/index.js';
import { createBankingMcpServer } from './server.js';

// Modo demo para inspeccionar el servidor con cualquier cliente MCP (p.ej. MCP Inspector).
const uid = process.env.MCP_UID;
if (!uid) {
  console.error('Define MCP_UID con el uid del usuario a usar.');
  process.exit(1);
}

const server = createBankingMcpServer({ store: createStore(), uid });
await server.connect(new StdioServerTransport());
