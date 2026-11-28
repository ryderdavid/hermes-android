import { readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { type Plugin, defineConfig } from 'vite';

const here = dirname(fileURLToPath(import.meta.url));
const reactFlowVersion = (
  JSON.parse(readFileSync(resolve(here, 'node_modules/@xyflow/react/package.json'), 'utf8')) as { version: string }
).version;

/**
 * The page is loaded from app assets, possibly without CORS-capable
 * module loading, so the bundle is one classic script and one stylesheet
 * next to index.html.
 */
function classicScript(): Plugin {
  return {
    name: 'hermes-classic-script',
    enforce: 'post',
    transformIndexHtml: {
      order: 'post',
      handler(html) {
        return html
          .replace(/<script type="module" crossorigin src="([^"]+)"><\/script>/, '<script defer src="$1"></script>')
          .replace(/<link rel="stylesheet" crossorigin href=/, '<link rel="stylesheet" href=');
      },
    },
  };
}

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

export default defineConfig({
  root: here,
  base: './',
  define: {
    __REACT_FLOW_VERSION__: JSON.stringify(reactFlowVersion),
  },
  plugins: [classicScript(), bundledPackages()],
  build: {
    outDir: resolve(here, '../../assets/canvas'),
    emptyOutDir: true,
    assetsDir: '',
    cssCodeSplit: false,
    modulePreload: false,
    sourcemap: false,
    target: 'es2020',
    rollupOptions: {
      output: {
        format: 'iife',
        entryFileNames: 'canvas.js',
        assetFileNames: 'canvas[extname]',
      },
    },
  },
  server: { host: '127.0.0.1', port: 5199, strictPort: true },
  preview: { host: '127.0.0.1', port: 5198, strictPort: true },
});
