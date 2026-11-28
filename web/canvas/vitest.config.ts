import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vitest/config';

const here = dirname(fileURLToPath(import.meta.url));
const reactFlowVersion = (
  JSON.parse(readFileSync(resolve(here, 'node_modules/@xyflow/react/package.json'), 'utf8')) as { version: string }
).version;

export default defineConfig({
  root: here,
  define: { __REACT_FLOW_VERSION__: JSON.stringify(reactFlowVersion) },
  test: {
    environment: 'jsdom',
    include: ['test/**/*.test.ts', 'test/**/*.test.tsx'],
    setupFiles: ['test/setup.ts'],
    css: false,
    restoreMocks: true,
  },
});
