// Builds web/mock_studio into assets/mock_studio/ at the repository root:
// studio.js (vite, one classic script), index.html and poster.html,
// studio.css, the four packs with their icon glyphs, packs/manifest.json
// and the licence list. Fixed names, no timestamps: a rebuild without source
// changes gives no diff.
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { cpSync, mkdirSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';

const here = resolve(dirname(fileURLToPath(import.meta.url)), '..');
const out = resolve(here, '../../assets/mock_studio');
const modules = resolve(here, 'node_modules');

rmSync(out, { recursive: true, force: true });
mkdirSync(resolve(out, 'packs'), { recursive: true });
execFileSync(resolve(modules, '.bin/vite'), ['build'], { cwd: here, stdio: 'inherit' });
for (const file of ['index.html', 'poster.html', 'studio.css']) cpSync(resolve(here, 'static', file), resolve(out, file));

const read = (path) => readFileSync(path, 'utf8');
const packs = JSON.parse(read(resolve(here, 'packs/packs.json')));
const iconMap = JSON.parse(read(resolve(here, 'packs/icons.json')));
const common = read(resolve(here, 'packs/common.css'));

function dataUri(svg) {
  const text = svg.replace(/<!--[\s\S]*?-->/g, '').replace(/\s+/g, ' ').replace(/> </g, '><').trim().replace(/"/g, "'");
  return `url("data:image/svg+xml,${text.replace(/%/g, '%25').replace(/#/g, '%23').replace(/</g, '%3C').replace(/>/g, '%3E')}")`;
}

function glyph(set, name, stroke) {
  if (set === 'material') {
    const svg = read(resolve(modules, '@material-symbols/svg-400/rounded', `${name}.svg`));
    return dataUri(svg.replace(/ width="48" height="48"/, ''));
  }
  const svg = read(resolve(modules, 'lucide-static/icons', `${name}.svg`));
  return dataUri(
    svg
      .replace(/\s*class="[^"]*"/, '')
      .replace(/\s*width="24"\s*height="24"/, '')
      .replace(/stroke="currentColor"/, 'stroke="black"')
      .replace(/stroke-width="2"/, `stroke-width="${stroke}"`),
  );
}

function icons(id, pack) {
  const name = (entry, canonical) => (pack.icons === 'material' ? entry.material ?? canonical : entry.lucide);
  const scope = `:where(.pk-root[data-pack="${id}"])`;
  const lines = [`/* Icon glyphs (${pack.icons === 'material' ? 'Material Symbols Rounded, Apache-2.0' : 'Lucide, ISC'}) */`];
  lines.push(`${scope} .pk-icon { --pk-glyph: ${glyph(pack.icons, name(iconMap.fallback, 'circle'), pack.stroke)}; }`);
  for (const [canonical, entry] of Object.entries(iconMap.icons)) {
    lines.push(`${scope} .pk-icon[data-icon="${canonical}"] { --pk-glyph: ${glyph(pack.icons, name(entry, canonical), pack.stroke)}; }`);
  }
  return lines.join('\n');
}

/** The pack's dark tokens again, for a standalone export with no data-theme. */
function darkMedia(id, source) {
  const block = source.match(new RegExp(`:where\\(\\.pk-root\\[data-pack="${id}"\\]\\[data-theme="dark"\\]\\) \\{([^}]*)\\}`));
  if (!block) throw new Error(`${id}: no dark token block`);
  return `@media (prefers-color-scheme: dark) {\n  :where(.pk-root[data-pack="${id}"]:not([data-theme])) {${block[1]}}\n}`;
}

const manifest = {};
for (const [id, pack] of Object.entries(packs)) {
  if (id.startsWith('_')) continue;
  const source = read(resolve(here, 'packs', pack.file));
  const headerEnd = source.indexOf('*/') + 2;
  const css = [source.slice(0, headerEnd), common.trim(), source.slice(headerEnd).trim(), icons(id, pack), darkMedia(id, source)].join('\n\n') + '\n';
  writeFileSync(resolve(out, 'packs', pack.file), css);
  const hash = createHash('sha256').update(css).digest('hex').slice(0, 10);
  manifest[id] = { file: pack.file, version: `${pack.version}+${hash}`, label: pack.label, floor: pack.floor };
}
writeFileSync(resolve(out, 'packs/manifest.json'), `${JSON.stringify(manifest, null, 2)}\n`);

const licence = (path) => read(resolve(modules, path)).trim();
writeFileSync(
  resolve(out, 'THIRD_PARTY_LICENSES.md'),
  [
    '# Third-party licences (assets/mock_studio)',
    '',
    'The pack icon glyphs are drawn from these icon sets, inlined as data: URLs in packs/*.css.',
    '',
    '## Material Symbols (@material-symbols/svg-400), Apache License 2.0',
    '',
    'Copyright Google LLC. Licensed under the Apache License, Version 2.0; the full text is at',
    'https://www.apache.org/licenses/LICENSE-2.0 and in the package as LICENSE.',
    '',
    '## Lucide (lucide-static), ISC License',
    '',
    licence('lucide-static/LICENSE'),
    '',
  ].join('\n'),
);
console.log(`built ${out}`);
