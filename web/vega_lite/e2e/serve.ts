import { readFileSync } from 'node:fs';
import { dirname, extname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import type { Page } from '@playwright/test';

const here = dirname(fileURLToPath(import.meta.url));
export const BUNDLE = resolve(here, '../../../assets/vega_lite');
export const ORIGIN = 'https://appassets.androidplatform.net';
const kt = readFileSync(
  resolve(here, '../../../android/app/src/main/kotlin/com/hermesagent/hermes_android/trustedhost/TrustedHostWebView.kt'),
  'utf8',
);
/** The trusted host's response header, read from the Kotlin source. */
export const RESPONSE_CSP = [...(kt.match(/const val RESPONSE_CSP =([\s\S]*?)\n\n/)?.[1] ?? '').matchAll(/"([^"]*)"/g)]
  .map((m) => m[1])
  .join('');
const TYPES: Record<string, string> = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' };

/**
 * Serves the bundle at ORIGIN/vega_lite/ with the header CSP, as
 * TrustedHostWebView does; everything else is refused. Returns the URLs
 * served and refused.
 */
export async function serveBundle(page: Page): Promise<{ served: string[]; refused: string[] }> {
  const served: string[] = [];
  const refused: string[] = [];
  await page.route('**/*', async (route) => {
    const url = new URL(route.request().url());
    if (url.origin !== ORIGIN || !url.pathname.startsWith('/vega_lite/')) {
      refused.push(url.href);
      return route.fulfill({ status: 403, body: '' });
    }
    const path = url.pathname.slice('/vega_lite/'.length);
    try {
      const body = readFileSync(resolve(BUNDLE, path));
      served.push(path);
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
  return { served, refused };
}

const FIXTURES = resolve(here, '../../../test/fixtures/ui_surfaces/gateway');

/** The Hermes wrapper of a gateway fixture: vega_lite/<name> or vega_lite_render/<name>'s envelope. */
export function wrapper(name: string): Record<string, unknown> {
  const fixture = JSON.parse(readFileSync(resolve(FIXTURES, `${name}.json`), 'utf8'));
  return fixture.payload ?? fixture.envelope.payload;
}
