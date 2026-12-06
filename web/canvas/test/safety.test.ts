import { readFileSync, readdirSync, statSync } from 'node:fs';
import { join, resolve } from 'node:path';
import { describe, expect, it } from 'vitest';
import { exportLayout } from '../src/export/raster';
import { cardView } from '../src/model/geometry';
import type { CanvasDocument } from '../src/model/types';
import { resolveColors } from '../src/ui/theme';
import { lightTheme, sampleDocument, sampleFacts } from './fixtures';

function sourceFiles(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    return statSync(path).isDirectory() ? sourceFiles(path) : /\.(ts|tsx|css)$/.test(name) ? [path] : [];
  });
}

const root = resolve(__dirname, '..');
const files = sourceFiles(join(root, 'src'));

describe('the page source', () => {
  const forbidden: [string, RegExp][] = [
    ['eval', /\beval\s*\(/],
    ['new Function', /new\s+Function\b/],
    ['innerHTML', /\b(innerHTML|outerHTML)\b/],
    ['dangerouslySetInnerHTML', /dangerouslySetInnerHTML/],
    ['insertAdjacentHTML', /insertAdjacentHTML/],
    ['document.write', /document\.write/],
    ['script or style injection', /createElement\(\s*['"](script|style|link|iframe)['"]/],
    ['a network call', /\b(fetch\s*\(|XMLHttpRequest|WebSocket|EventSource|sendBeacon|importScripts)\b/],
    ['storage', /\b(localStorage|sessionStorage|indexedDB|document\.cookie)\b/],
    ['a remote URL', /https?:\/\//],
  ];
  it('has files to check', () => {
    expect(files.length).toBeGreaterThan(15);
  });
  it.each(forbidden)('never uses %s', (_name, pattern) => {
    const hits = files.filter((file) => pattern.test(readFileSync(file, 'utf8')));
    expect(hits).toEqual([]);
  });

  it('the page template carries the strict content security policy', () => {
    const html = readFileSync(join(root, 'index.html'), 'utf8');
    const policy = html.match(/http-equiv="Content-Security-Policy"\s+content="([^"]+)"/)?.[1] ?? '';
    const directives = Object.fromEntries(
      policy.split(';').map((d) => {
        const [name, ...values] = d.trim().split(/\s+/);
        return [name, values.join(' ')];
      }),
    );
    expect(directives).toEqual({
      'default-src': "'none'",
      'script-src': "'self'",
      'style-src': "'self'",
      'img-src': 'data:',
      'connect-src': "'none'",
      'base-uri': "'none'",
      'form-action': "'none'",
      'require-trusted-types-for': "'script'",
      'trusted-types': "'none'",
    });
    expect(policy).not.toContain('unsafe');
  });
});

describe('export layout', () => {
  it('covers the whole document and never exceeds the longest side', () => {
    const layout = exportLayout(sampleDocument(), 2048);
    expect(Math.max(layout.width, layout.height)).toBeLessThanOrEqual(2048);
    expect(layout.width).toBeGreaterThan(layout.height);
    expect(layout.originX).toBeLessThan(0);
    const small = exportLayout(sampleDocument(), 512);
    expect(Math.max(small.width, small.height)).toBe(512);
  });

  it('bounds a huge document', () => {
    const doc: CanvasDocument = {
      schema: 1,
      elements: [
        { id: 'a', kind: 'node', label: '', x: -50000, y: 0, w: 10, h: 10 },
        { id: 'b', kind: 'node', label: '', x: 50000, y: 90000, w: 10, h: 10 },
      ],
    };
    const layout = exportLayout(doc, 2048);
    expect(layout.width).toBe(2048);
    expect(layout.height).toBeLessThan(2048);
    expect(layout.scale).toBeLessThan(0.03);
  });

  it('gives an empty document a small blank picture', () => {
    expect(exportLayout({ schema: 1, elements: [] }, 2048)).toMatchObject({ width: 256, height: 256 });
  });
});

describe('card state', () => {
  it('is stale without facts, stale when told so, healthy otherwise', () => {
    const doc = sampleDocument();
    const facts = sampleFacts();
    const card = (id: string) => {
      const el = doc.elements.find((e) => e.id === id);
      if (!el) throw new Error('fixture');
      return cardView(el, facts);
    };
    expect(card('c_thread')).toMatchObject({ stale: false, status: 'running', progress: 0.6, hasFacts: true });
    expect(card('c_lost')).toMatchObject({ stale: true, status: 'done', hasFacts: true });
    expect(card('c_bead')).toMatchObject({ stale: true, status: 'unknown', hasFacts: false, readAt: null });
  });

  it('treats an unknown status as unknown and clamps progress', () => {
    const el = { id: 'c', kind: 'card', label: 'L' };
    expect(cardView(el, { c: { status: 'exploded', progress: 7 } })).toMatchObject({ status: 'unknown', progress: 1 });
  });
});

describe('theme fallbacks', () => {
  it('uses neutral greys for colours the app did not send', () => {
    const colors = resolveColors({ dark: false, text_scale: 1, reduce_motion: false, colors: { primary: '#123456' } });
    expect(colors.primary).toBe('#123456');
    for (const [key, value] of Object.entries(colors)) {
      if (key === 'primary') continue;
      const [r, g, b] = [1, 3, 5].map((i) => value.slice(i, i + 2));
      expect(r === g && g === b, `${key} ${value} is grey`).toBe(true);
    }
    expect(resolveColors(lightTheme()).ok).toBe('#2e6b3a');
  });
});

describe('fact text', () => {
  it('shows Markdown emphasis as plain words', () => {
    const el = { id: 'c', kind: 'card', ref: { kind: 'thread', id: 't1' } } as never;
    const view = cardView(el, {
      c: { title: '**Ship** the `release`', detail: '## Goal\n**Check** the *build* and __tag__ it; keep snake_case_names and 2 * 3 * 4', status: 'running' },
    });
    expect(view.title).toBe('Ship the release');
    expect(view.detail).toBe('Goal\nCheck the build and tag it; keep snake_case_names and 2 * 3 * 4');
    expect(cardView(el, { c: { detail: 'an unclosed **marker' } }).detail).toBe('an unclosed marker');
  });
});
