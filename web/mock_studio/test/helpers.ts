import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { MockNode } from '../src/tree';
import type { MockRule } from '../src/rules';

const here = dirname(fileURLToPath(import.meta.url));

export function fixture(name: 'coordinator_threads' | 'astro_sequencer_hud'): { tree: MockNode[]; rules: MockRule[] } {
  return JSON.parse(readFileSync(resolve(here, 'fixtures', `${name}.json`), 'utf8'));
}

export function container(): HTMLElement {
  document.body.replaceChildren();
  const div = document.createElement('div');
  div.id = 'studio';
  document.body.appendChild(div);
  return div;
}
