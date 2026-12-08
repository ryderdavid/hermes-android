// Checks the built bundle in assets/vega_lite: only the expected files, no
// URL that could be fetched at run time, no markup sink, the canvas page's
// content security policy, the size budget (design: vega + vega-lite +
// vega-interpreter about 900 KB minified), and that no other bundled page
// carries Vega, so Vega is loaded only when a Vega-Lite surface opens.
//
// Vega's own code still holds `Function(` (d3-dsv's CSV row converter and
// vega-runtime's default code generator). The page never reaches the code
// generator (it passes vega-interpreter), and under the page's CSP (no
// 'unsafe-eval', Trusted Types 'none') any call is refused by the browser;
// e2e/page.spec.ts proves no policy violation while every fixture draws.
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const assets = resolve(here, '../../../assets');
const out = join(assets, 'vega_lite');
const EXPECTED = ['THIRD_PARTY_LICENSES.md', 'index.html', 'vega_lite.css', 'vega_lite.js'];
const MAX_SCRIPT_BYTES = 1_000_000;
// Text in the bundle that is never requested: XML namespaces, the authors'
// pages and repository links in vega-lite's package data, and the Vega
// schema id vega-lite writes into the specs it compiles.
const INERT = [
  /^http:\/\/www\.w3\.org\/(1999\/xlink|2000\/svg|2000\/xmlns\/)$/,
  /^https:\/\/vega\.github\.io\/schema\/vega\/v5\.json$/,
  /^https:\/\/vega\.github\.io\/vega-lite\/$/,
  /^https:\/\/github\.com\/vega\/vega-lite(\.git|\/issues(\/\d+)?)$/,
  /^https?:\/\/(kanitw\.yellowpigz\.com|arvindsatya\.com|jheer\.org|www\.domoritz\.de)$/,
];
const canvasPolicy = readFileSync(resolve(here, '../../canvas/index.html'), 'utf8').match(
  /http-equiv="Content-Security-Policy"\s+content="([^"]+)"/,
)?.[1];

const files = readdirSync(out).sort();
const problems = [];
if (JSON.stringify(files) !== JSON.stringify(EXPECTED)) problems.push(`unexpected files: ${files.join(', ')}`);

for (const file of files) {
  if (file === 'THIRD_PARTY_LICENSES.md') continue;
  const text = readFileSync(join(out, file), 'utf8');
  for (const match of text.matchAll(/https?:\/\/[^\s"'`)<>\\]+/g)) {
    if (!INERT.some((pattern) => pattern.test(match[0]))) problems.push(`${file}: unexpected URL ${match[0]}`);
  }
  if (/\.(js|css)$/.test(file)) {
    for (const pattern of [/@import\s/, /@font-face/, /url\(\s*['"]?(?!data:)[a-z]+:/i, /\bfetch\(/, /XMLHttpRequest/, /WebSocket/, /sendBeacon/, /importScripts/]) {
      if (pattern.test(text)) problems.push(`${file}: contains ${pattern}`);
    }
  }
  if (file === 'vega_lite.js') {
    for (const pattern of [/innerHTML/, /outerHTML/, /insertAdjacentHTML/, /document\.write/, /DOMParser/, /srcdoc/, /createContextualFragment/, /new Function/, /trustedTypes/, /setAttribute\(\s*['"`]style/]) {
      if (pattern.test(text)) problems.push(`vega_lite.js: contains ${pattern}`);
    }
  }
}
const html = readFileSync(join(out, 'index.html'), 'utf8');
const policy = html.match(/http-equiv="Content-Security-Policy"\s+content="([^"]+)"/)?.[1];
if (!canvasPolicy || policy !== canvasPolicy) problems.push(`index.html: content security policy is "${policy}"`);
if (/<script(?![^>]*\ssrc=)/.test(html) || /<style/.test(html) || /\sstyle=/.test(html) || /\son[a-z]+=/.test(html)) {
  problems.push('index.html has inline script, style or event handlers');
}
const script = statSync(join(out, 'vega_lite.js')).size;
if (script > MAX_SCRIPT_BYTES) problems.push(`vega_lite.js is ${script} bytes, over ${MAX_SCRIPT_BYTES}`);
// Lazy: the canvas and MockStudio pages, loaded for other surfaces, carry no Vega.
for (const other of ['canvas/canvas.js', 'mock_studio/studio.js']) {
  const text = readFileSync(join(assets, other), 'utf8');
  if (/vega-lite|vega-interpreter|expressionInterpreter/.test(text)) problems.push(`${other} carries Vega`);
}

if (problems.length) {
  console.error(`Bundle check failed:\n- ${problems.join('\n- ')}`);
  process.exit(1);
}
console.log(`Bundle check passed: ${files.length} files, vega_lite.js ${script} bytes (budget ${MAX_SCRIPT_BYTES}); no other page carries Vega.`);
