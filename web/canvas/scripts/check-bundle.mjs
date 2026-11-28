// Checks the built bundle in assets/canvas: only the expected files, no
// URL that could be fetched at run time, and the content security policy.
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const out = resolve(dirname(fileURLToPath(import.meta.url)), '../../../assets/canvas');
const EXPECTED = ['THIRD_PARTY_LICENSES.md', 'canvas.css', 'canvas.js', 'index.html'];
const files = readdirSync(out).sort();
const problems = [];
if (JSON.stringify(files) !== JSON.stringify(EXPECTED)) problems.push(`unexpected files: ${files.join(', ')}`);

// URLs that are text, never a request: React Flow's attribution link (kept
// on purpose, opened only if the owner taps it and the host allows it),
// XML namespaces, and URLs inside error messages.
const KNOWN_INERT = [
  /^https:\/\/reactflow\.dev/,
  /^https:\/\/react\.dev\/errors\//,
  /^http:\/\/www\.w3\.org\//,
  // React Flow builds its error-help link from a template string.
  /^https:\/\/\$\{\w+\}flow\.dev\/error/,
];

let total = 0;
const found = new Map();
for (const file of files) {
  const path = join(out, file);
  total += statSync(path).size;
  if (file === 'THIRD_PARTY_LICENSES.md') continue;
  const text = readFileSync(path, 'utf8');
  for (const match of text.matchAll(/https?:\/\/[^\s"'`)<>\\]+/g)) {
    const url = match[0];
    found.set(url, (found.get(url) ?? new Set()).add(file));
    if (!KNOWN_INERT.some((p) => p.test(url))) problems.push(`${file}: unexpected URL ${url}`);
  }
  if (/\.(js|css)$/.test(file)) {
    for (const pattern of [/@import\s/, /url\(\s*['"]?(?!data:)[a-z]+:/i, /\bfetch\(/, /XMLHttpRequest/, /new WebSocket/, /sendBeacon/, /importScripts/]) {
      if (pattern.test(text)) problems.push(`${file}: contains ${pattern}`);
    }
  }
}

const html = readFileSync(join(out, 'index.html'), 'utf8');
const policy = html.match(/http-equiv="Content-Security-Policy"\s+content="([^"]+)"/)?.[1] ?? '';
const WANT = "default-src 'none'; script-src 'self'; style-src 'self'; img-src data: blob:; connect-src 'none'; base-uri 'none'; form-action 'none'";
if (policy !== WANT) problems.push(`content security policy is "${policy}"`);
if (/<script(?![^>]*\ssrc=)/.test(html) || /<style/.test(html) || /\sstyle=/.test(html) || /\son[a-z]+=/.test(html)) {
  problems.push('index.html has inline script, style or event handlers');
}
if (!/<script defer src="\.\/canvas\.js"><\/script>/.test(html) || !/<link rel="stylesheet" href="\.\/canvas\.css">/.test(html)) {
  problems.push('index.html does not load ./canvas.js and ./canvas.css as expected');
}

console.log('URLs in the bundle (text only, none is requested by the page):');
for (const [url, where] of [...found].sort()) console.log(`  ${url}  [${[...where].join(', ')}]`);
for (const file of files) console.log(`  ${String(statSync(join(out, file)).size).padStart(8)}  ${file}`);
console.log(`  ${String(total).padStart(8)}  total bytes`);
if (problems.length > 0) {
  console.error(`Bundle check FAILED:\n- ${[...new Set(problems)].join('\n- ')}`);
  process.exit(1);
}
console.log('Bundle check passed.');
