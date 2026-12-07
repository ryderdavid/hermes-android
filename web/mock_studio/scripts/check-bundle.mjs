// Checks the built bundle in assets/mock_studio: only the expected files,
// no URL that could be fetched at run time, no markup sink in the script,
// and the same content security policy as the canvas page on both pages.
import { readFileSync, readdirSync, statSync } from 'node:fs';
import { dirname, join, relative, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = dirname(fileURLToPath(import.meta.url));
const out = resolve(here, '../../../assets/mock_studio');
const EXPECTED = [
  'THIRD_PARTY_LICENSES.md',
  'index.html',
  'packs/ios26.css',
  'packs/m3e.css',
  'packs/macos26.css',
  'packs/manifest.json',
  'packs/websaas.css',
  'poster.html',
  'studio.css',
  'studio.js',
];
const canvasPolicy = readFileSync(resolve(here, '../../canvas/index.html'), 'utf8').match(
  /http-equiv="Content-Security-Policy"\s+content="([^"]+)"/,
)?.[1];

function walk(dir) {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? walk(path) : [relative(out, path)];
  });
}
const files = walk(out).sort();
const problems = [];
if (JSON.stringify(files) !== JSON.stringify(EXPECTED)) problems.push(`unexpected files: ${files.join(', ')}`);

let total = 0;
for (const file of files) {
  const path = join(out, file);
  total += statSync(path).size;
  if (file === 'THIRD_PARTY_LICENSES.md') continue;
  const text = readFileSync(path, 'utf8');
  for (const match of text.matchAll(/https?:\/\/[^\s"'`)<>\\]+/g)) {
    if (!/^http:\/\/www\.w3\.org\/2000\/svg/.test(match[0])) problems.push(`${file}: unexpected URL ${match[0]}`);
  }
  if (/\.(js|css)$/.test(file)) {
    for (const pattern of [/@import\s/, /@font-face/, /url\(\s*['"]?(?!data:)[a-z]+:/i, /\bfetch\(/, /XMLHttpRequest/, /WebSocket/, /sendBeacon/, /importScripts/, /createObjectURL/]) {
      if (pattern.test(text)) problems.push(`${file}: contains ${pattern}`);
    }
  }
  if (file === 'studio.js') {
    for (const pattern of [/innerHTML/, /outerHTML/, /insertAdjacentHTML/, /document\.write/, /DOMParser/, /srcdoc/, /createContextualFragment/, /\beval\(/, /new Function/, /trustedTypes/, /setAttribute\(\s*['"]style/]) {
      if (pattern.test(text)) problems.push(`studio.js: contains ${pattern}`);
    }
  }
}
for (const page of ['index.html', 'poster.html']) {
  const html = readFileSync(join(out, page), 'utf8');
  const policy = html.match(/http-equiv="Content-Security-Policy"\s+content="([^"]+)"/)?.[1];
  if (!canvasPolicy || policy !== canvasPolicy) problems.push(`${page}: content security policy is "${policy}"`);
  if (/<script(?![^>]*\ssrc=)/.test(html) || /<style/.test(html) || /\sstyle=/.test(html) || /\son[a-z]+=/.test(html)) {
    problems.push(`${page} has inline script, style or event handlers`);
  }
}
const manifest = JSON.parse(readFileSync(join(out, 'packs/manifest.json'), 'utf8'));
for (const id of ['android-m3e', 'ios-26', 'macos-26', 'web-saas']) {
  if (typeof manifest[id]?.version !== 'string') problems.push(`manifest: no version for ${id}`);
}
if (total > 1_500_000) problems.push(`bundle is ${total} bytes`);

if (problems.length) {
  console.error(`Bundle check failed:\n- ${problems.join('\n- ')}`);
  process.exit(1);
}
console.log(`Bundle check passed: ${files.length} files, ${total} bytes.`);
