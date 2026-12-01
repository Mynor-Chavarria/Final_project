import { applicationDefault, getApps, initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { FirestoreStore } from './firestore.js';
import { MemoryStore } from './memory.js';
import { seedMemory } from './seed-data.js';
import type { Store } from './store.js';

export function createStore(): Store {
  if (process.env.STORE === 'memory') {
    const store = new MemoryStore();
    seedMemory(store, 'dev-user');
    return store;
  }
  if (!getApps().length) {
    initializeApp({
      credential: applicationDefault(),
      projectId: process.env.FIREBASE_PROJECT_ID || undefined,
    });
  }
  const db = getFirestore();
  db.settings({ ignoreUndefinedProperties: true });
  return new FirestoreStore(db);
}
