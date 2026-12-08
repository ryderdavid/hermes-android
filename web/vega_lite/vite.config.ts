import { writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { type Plugin, defineConfig } from 'vite';

const here = dirname(fileURLToPath(import.meta.url));

/** Records which npm packages ended up in the bundle, for the licence list. */
function bundledPackages(): Plugin {
  return {
    name: 'hermes-bundled-packages',
    generateBundle(_options, bundle) {
      const names = new Set<string>();
      for (const chunk of Object.values(bundle)) {
        if (chunk.type !== 'chunk') continue;
        for (const id of Object.keys(chunk.modules)) {
          const at = id.lastIndexOf('/node_modules/');
          if (at < 0) continue;
          const parts = id.slice(at + '/node_modules/'.length).split('/');
          const name = parts[0]?.startsWith('@') ? `${parts[0]}/${parts[1]}` : parts[0];
          if (name) names.add(name);
        }
      }
      writeFileSync(resolve(here, 'bundled-packages.json'), `${JSON.stringify([...names].sort(), null, 2)}\n`);
    },
  };
}

/**
 * The page is loaded from app assets like the canvas and MockStudio pages,
 * so the bundle is one classic script, vega_lite.js, next to the
 * hand-written HTML in static/. The whole page is loaded only when a
 * Vega-Lite surface opens (its live view, or its poster capture): no other
 * page carries Vega. scripts/build.mjs runs this, then copies the HTML.
 */
export default defineConfig({
  root: here,
  logLevel: 'warn',
  plugins: [bundledPackages()],
  build: {
    outDir: resolve(here, '../../assets/vega_lite'),
    emptyOutDir: false,
    sourcemap: false,
    target: 'es2020',
    minify: true,
    lib: {
      entry: resolve(here, 'src/main.ts'),
      formats: ['iife'],
      name: 'HermesVegaLite',
      fileName: () => 'vega_lite.js',
    },
  },
});
