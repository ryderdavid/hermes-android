import { readFileSync } from 'node:fs';
import { dirname, extname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { Page } from '@playwright/test';

const here = dirname(fileURLToPath(import.meta.url));
export const BUNDLE = resolve(here, '../../../assets/mock_studio');
export const ORIGIN = 'https://appassets.androidplatform.net';
const kt = readFileSync(
  resolve(here, '../../../android/app/src/main/kotlin/com/hermesagent/hermes_android/trustedhost/TrustedHostWebView.kt'),
  'utf8',
);
/** The trusted host's response header, read from the Kotlin source. */
export const RESPONSE_CSP = [...(kt.match(/const val RESPONSE_CSP =([\s\S]*?)\n\n/)?.[1] ?? '').matchAll(/"([^"]*)"/g)]
  .map((m) => m[1])
  .join('');
const TYPES: Record<string, string> = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json' };

/** Serves the bundle at ORIGIN/mock_studio/ with the header CSP; everything else is refused. */
export async function serveBundle(page: Page, posterData?: unknown): Promise<string[]> {
  const refused: string[] = [];
  await page.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    if (url.origin !== ORIGIN || !url.pathname.startsWith('/mock_studio/')) {
      refused.push(url.href);
      return route.fulfill({ status: 403, body: '' });
    }
    const path = url.pathname.slice('/mock_studio/'.length);
    if (path === 'poster-data.js' && posterData !== undefined) {
      return route.fulfill({
        status: 200,
        headers: { 'Content-Type': 'text/javascript', 'Content-Security-Policy': RESPONSE_CSP },
        body: `window.HERMES_MOCK_POSTER = ${JSON.stringify(posterData)};\n`,
      });
    }
    try {
      const body = readFileSync(resolve(BUNDLE, path));
      return route.fulfill({
        status: 200,
        headers: { 'Content-Type': TYPES[extname(path)] ?? 'application/octet-stream', 'Content-Security-Policy': RESPONSE_CSP },
        body,
      });
    } catch {
      refused.push(url.href);
      return route.fulfill({ status: 403, body: '' });
    }
  });
  return refused;
}

export function fixture(name: string): { tree: unknown; rules: unknown } {
  return JSON.parse(readFileSync(resolve(here, '../test/fixtures', `${name}.json`), 'utf8'));
}
