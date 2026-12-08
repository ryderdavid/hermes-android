// The Vega-Lite posters the app's golden shows next to a native Chart of
// the same numbers (test/goldens/vega_lite_poster_golden_test.dart): the
// page in poster mode, in each variant's Hermes theme, at the card's poster
// size. With UPDATE_POSTERS=1 they are written to
// test/fixtures/vega_lite/posters/; otherwise each must exist and draw.
import { existsSync, mkdirSync, readFileSync, writeFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expect, test } from '@playwright/test';
import { ORIGIN, serveBundle } from './serve';
import { SIMPLE } from './specs';

const here = dirname(fileURLToPath(import.meta.url));
const OUT = resolve(here, '../../../test/fixtures/vega_lite/posters');
const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';
/** The golden's card: 412dp phone, the poster's bucketed width and 3:2. */
const WIDTH = 352;
const HEIGHT = 235;

for (const variant of ['light_blue', 'dark_blue', 'black_blue', 'light_gold', 'dark_gold', 'black_gold']) {
  test(`poster ${variant}`, async ({ page }) => {
    const theme = JSON.parse(readFileSync(resolve(here, 'themes', `${variant}.json`), 'utf8'));
    await serveBundle(page);
    await page.setViewportSize({ width: WIDTH, height: HEIGHT });
    await page.addInitScript(() => {
      const w = window as unknown as Record<string, unknown>;
      const sent: string[] = [];
      w.__sent = sent;
      w.hermesCanvasHost = { postMessage: (s: string) => sent.push(JSON.parse(s).type), onmessage: null };
    });
    await page.goto(`${ORIGIN}/vega_lite/index.html?channel=${CHANNEL}`);
    await page.waitForFunction(() => (window as unknown as { __sent: string[] }).__sent.includes('ready'));
    await page.evaluate(
      ([payload, theme, channel]) =>
        (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost.onmessage({
          data: JSON.stringify({ v: 1, channel, type: 'render', surface_id: 's_1', revision: 1, mode: 'poster', payload, theme }),
        }),
      [SIMPLE, theme, CHANNEL] as const,
    );
    await page.waitForFunction(() => (window as unknown as { __sent: string[] }).__sent.includes('rendered'));
    const png = await page.screenshot();
    const file = resolve(OUT, `simple_${variant}.png`);
    if (process.env.UPDATE_POSTERS === '1') {
      mkdirSync(OUT, { recursive: true });
      writeFileSync(file, png);
    }
    expect(existsSync(file)).toBe(true);
  });
}
