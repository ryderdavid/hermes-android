// The Vega-Lite page over a stand-in bridge, under the trusted host's header
// CSP (script-src 'self', no 'unsafe-eval', Trusted Types 'none'): every
// gateway fixture the gateway accepts draws with no policy violation (so no
// eval), the poster fills its frame, brushing works live, refused specs
// say why, and the page loads nothing but its own three files.
import { readFileSync } from 'node:fs';
import { dirname, resolve } from 'node:path';
import { fileURLToPath } from 'node:url';
import { expect, test, type Page } from '@playwright/test';
import { ORIGIN, RESPONSE_CSP, serveBundle, wrapper } from './serve';
import { CROSS, SIMPLE } from './specs';

const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';
// The app's light theme, as the Dart side builds it (kept in step by
// test/vega_lite_theme_test.dart).
const THEME = JSON.parse(readFileSync(resolve(dirname(fileURLToPath(import.meta.url)), 'themes', 'light_blue.json'), 'utf8'));

type Sent = Record<string, unknown> & { type: string };

async function open(page: Page) {
  const network = await serveBundle(page);
  const violations: string[] = [];
  page.on('console', (m) => {
    // The WebView knows the webrtc directive; desktop Chromium warns about it.
    if (m.type() === 'error' && !m.text().includes("directive 'webrtc'")) violations.push(m.text());
  });
  page.on('pageerror', (e) => violations.push(e.message));
  await page.addInitScript(() => {
    const w = window as unknown as Record<string, unknown>;
    const sent: unknown[] = [];
    const policy: string[] = [];
    w.__sent = sent;
    w.__policy = policy;
    document.addEventListener('securitypolicyviolation', (e) => policy.push(`${e.violatedDirective} ${e.blockedURI}`));
    w.hermesCanvasHost = { postMessage: (s: string) => sent.push(JSON.parse(s)), onmessage: null };
  });
  await page.goto(`${ORIGIN}/vega_lite/index.html?channel=${CHANNEL}`);
  await page.waitForFunction(() => ((window as unknown as { __sent: Sent[] }).__sent ?? []).some((m) => m.type === 'ready'));
  return { ...network, violations };
}

const sent = (page: Page) => page.evaluate(() => (window as unknown as { __sent: Sent[] }).__sent);
const policy = (page: Page) => page.evaluate(() => (window as unknown as { __policy: string[] }).__policy);

async function deliver(page: Page, message: Record<string, unknown>): Promise<void> {
  await page.evaluate(
    ([m, channel]) => {
      const host = (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost;
      host.onmessage({ data: JSON.stringify({ v: 1, channel, ...(m as object) }) });
    },
    [message, CHANNEL] as const,
  );
}

let revision = 0;
function render(payload: unknown, mode: 'live' | 'poster' = 'live') {
  return { type: 'render', surface_id: 's_1', revision: ++revision, mode, payload, theme: THEME };
}

/** The reply to the last render: `rendered` or `error`. */
async function reply(page: Page): Promise<Sent> {
  const want = revision;
  await expect
    .poll(async () => (await sent(page)).some((m) => (m.type === 'rendered' && m.revision === want) || m.type === 'error'))
    .toBe(true);
  const all = await sent(page);
  return all.filter((m) => m.type === 'rendered' || m.type === 'error').at(-1)!;
}

test('the page runs under the trusted host header CSP', () => {
  expect(RESPONSE_CSP).toContain("script-src 'self'");
  expect(RESPONSE_CSP).not.toContain('unsafe-eval');
  expect(RESPONSE_CSP).toContain("trusted-types 'none'");
});

test('ready names the engine', async ({ page }) => {
  await open(page);
  const ready = (await sent(page)).find((m) => m.type === 'ready')!;
  expect(ready.engine).toBe('vega_lite');
  expect(ready.engine_version).toMatch(/^5\./);
});

for (const name of [
  'vega_lite_render/valid_view',
  'vega_lite/valid_brush_datasets',
  'vega_lite/valid_faceted_benchmarks',
  'vega_lite/valid_forecast_band',
  'vega_lite/valid_generator',
]) {
  test(`${name} draws with no eval and no load`, async ({ page }) => {
    const { served, refused, violations } = await open(page);
    for (const mode of ['live', 'poster'] as const) {
      await deliver(page, render(wrapper(name), mode));
      const m = await reply(page);
      expect(m, JSON.stringify(m)).toMatchObject({ type: 'rendered', surface_id: 's_1' });
      expect(m.width).toBeGreaterThan(0);
      expect(m.height).toBeGreaterThan(0);
      expect(await page.locator('#chart canvas').count()).toBe(1);
    }
    expect(await policy(page)).toEqual([]);
    expect(violations).toEqual([]);
    expect(refused).toEqual([]);
    // Lazy and closed: the page's own three files, nothing else.
    expect([...new Set(served)].sort()).toEqual(['index.html', 'vega_lite.css', 'vega_lite.js']);
  });
}

test('the poster fills its frame', async ({ page }) => {
  await page.setViewportSize({ width: 360, height: 240 });
  await open(page);
  // A single view with continuous axes fills the frame.
  await deliver(page, render(SIMPLE, 'poster'));
  expect(await reply(page)).toMatchObject({ type: 'rendered', width: 360, height: 240 });
  // A faceted view, or one with discrete axes, keeps its own size: scaled
  // down to fit, and centred.
  for (const name of ['vega_lite/valid_faceted_benchmarks', 'vega_lite_render/valid_view']) {
    await deliver(page, render(wrapper(name), 'poster'));
    await reply(page);
    const box = (await page.locator('#chart canvas').boundingBox())!;
    expect(box.x, name).toBeGreaterThanOrEqual(0);
    expect(box.y, name).toBeGreaterThanOrEqual(0);
    expect(box.x + box.width, name).toBeLessThanOrEqual(360.5);
    expect(box.y + box.height, name).toBeLessThanOrEqual(240.5);
    expect(Math.abs(box.x - (360 - box.x - box.width)), name).toBeLessThan(1.5);
  }
});

for (const input of ['mouse', 'finger'] as const) {
  test(`brushing cross-filters in the live view (${input})`, async ({ page }) => {
    await page.setViewportSize({ width: 412, height: 700 });
    await open(page);
    await deliver(page, render(CROSS, 'live'));
    expect((await reply(page)).type).toBe('rendered');
    const canvas = page.locator('#chart canvas');
    const box = (await canvas.boundingBox())!;
    // The bars below the brushed chart.
    const bars = { x: box.x, y: box.y + box.height * 0.55, width: box.width, height: box.height * 0.45 };
    const before = await page.screenshot({ clip: bars });
    const from = { x: box.x + box.width * 0.3, y: box.y + box.height * 0.2 };
    const to = { x: box.x + box.width * 0.5, y: box.y + box.height * 0.25 };
    if (input === 'mouse') {
      await page.mouse.move(from.x, from.y);
      await page.mouse.down();
      await page.mouse.move(to.x, to.y, { steps: 8 });
      await page.mouse.up();
    } else {
      // A finger drag, as the WebView gets it: touch events become pointer
      // events, and the canvas takes the drag (touch-action: none).
      const cdp = await page.context().newCDPSession(page);
      const touch = async (type: 'touchStart' | 'touchMove' | 'touchEnd', x: number, y: number) =>
        cdp.send('Input.dispatchTouchEvent', { type, touchPoints: type === 'touchEnd' ? [] : [{ x, y }] });
      await touch('touchStart', from.x, from.y);
      for (let i = 1; i <= 8; i++) await touch('touchMove', from.x + ((to.x - from.x) * i) / 8, from.y + ((to.y - from.y) * i) / 8);
      await touch('touchEnd', to.x, to.y);
    }
    await page.waitForTimeout(150);
    const after = await page.screenshot({ clip: bars });
    // The bars below now count only the brushed points.
    expect(Buffer.compare(before, after)).not.toBe(0);
    expect(await policy(page)).toEqual([]);
  });
}

test('a poster takes no pointer', async ({ page }) => {
  await open(page);
  await deliver(page, render(wrapper('vega_lite/valid_brush_datasets'), 'poster'));
  await reply(page);
  expect(await page.locator('.chart').evaluate((e) => getComputedStyle(e).pointerEvents)).toBe('none');
});

test('refused specs say why and draw nothing', async ({ page }) => {
  const { refused } = await open(page);
  const cases: [string, string][] = [
    ['vega_lite/invalid_data_url', 'remote_data'],
    ['vega_lite/invalid_lookup_url', 'remote_data'],
    ['vega_lite/invalid_usermeta', 'outside_view'],
    ['vega_lite/invalid_missing_provenance', 'missing_provenance'],
    ['vega_lite/invalid_vega_spec', 'invalid_spec'],
  ];
  for (const [name, code] of cases) {
    await deliver(page, render(wrapper(name)));
    expect(await reply(page), name).toMatchObject({ type: 'error', surface_id: 's_1', message: code });
    expect(await page.locator('#chart canvas').count()).toBe(0);
  }
  expect(refused).toEqual([]);
});

test('the page policy refuses code from strings', async ({ page }) => {
  await open(page);
  // The guard the interpreter keeps the page inside: a string turned into
  // code (setTimeout with a string, like eval or Function) is refused.
  const threw = await page.evaluate(() => {
    try {
      setTimeout('document.title = "ran"', 0);
      return false;
    } catch {
      return true;
    }
  });
  expect(threw).toBe(true);
  expect((await policy(page)).some((p) => p.startsWith('require-trusted-types-for'))).toBe(true);
});

test('messages on another channel or version are ignored', async ({ page }) => {
  await open(page);
  await page.evaluate(() => {
    const host = (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost;
    host.onmessage({ data: JSON.stringify({ v: 1, channel: 'other', type: 'render', surface_id: 's', revision: 1 }) });
    host.onmessage({ data: JSON.stringify({ v: 2, channel: 'x', type: 'render' }) });
    host.onmessage({ data: '{' });
  });
  await page.waitForTimeout(50);
  expect((await sent(page)).map((m) => m.type)).toEqual(['ready']);
});
