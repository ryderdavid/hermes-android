import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { defineConfig } from 'vite';

const here = dirname(fileURLToPath(import.meta.url));

/**
 * The page is loaded from app assets and, for posters, from a file: URL in
 * headless Chromium, where module scripts do not load. So the bundle is one
 * classic script, studio.js, next to the hand-written HTML in static/.
 * scripts/build.mjs runs this, then copies the HTML and builds the packs.
 */
export default defineConfig({
  root: here,
  logLevel: 'warn',
  build: {
    outDir: resolve(here, '../../assets/mock_studio'),
    emptyOutDir: false,
    sourcemap: false,
    target: 'es2020',
    minify: true,
    lib: {
      entry: resolve(here, 'src/main.ts'),
      formats: ['iife'],
      name: 'HermesMockStudio',
      fileName: () => 'studio.js',
    },
  },
});
