// The artboard (design MS8b) in the live page under the header CSP: 16
// frames in one document, how long they take and how much heap they use,
// picks that carry their frame, lazy frames, and goldens in the app's
// light, dark and black appearances. Update the goldens with
// `npx playwright test e2e/artboard.spec.ts --update-snapshots` after an
// intended change.
import { expect, test, type Page } from '@playwright/test';
import { ORIGIN, fixture, serveBundle } from './serve';

const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';
const PACKS = ['android-m3e', 'ios-26', 'macos-26', 'web-saas'];
const STATES = ['populated', 'loading', 'empty', 'error'];
const LABELS = {
  states: { populated: 'Populated', loading: 'Loading', empty: 'Empty', error: 'Error' },
  packs: { 'android-m3e': 'Android', 'ios-26': 'iOS', 'macos-26': 'macOS', 'web-saas': 'Web' },
};
// The app's colours as the Studio passes them (ColorScheme roles of the
// fallback seed, rounded; black is the pure black theme's surface).
const APPEARANCES = {
  light: { theme: 'light', accent: { primary: '#65558f', on_primary: '#ffffff', board: '#fdf7ff', on_surface_variant: '#49454e', outline_variant: '#cac4cf' } },
  dark: { theme: 'dark', accent: { primary: '#cfbdfe', on_primary: '#36265d', board: '#141218', on_surface_variant: '#cac4cf', outline_variant: '#49454e' } },
  black: { theme: 'dark', accent: { primary: '#cfbdfe', on_primary: '#36265d', board: '#000000', on_surface_variant: '#cac4cf', outline_variant: '#49454e' } },
} as const;

type Sent = Record<string, unknown>[];

async function open(page: Page): Promise<{ refused: string[]; errors: string[] }> {
  const errors: string[] = [];
  page.on('console', (m) => m.type() === 'error' && !m.text().includes("directive 'webrtc'") && errors.push(m.text()));
  page.on('pageerror', (e) => errors.push(String(e)));
  const refused = await serveBundle(page);
  await page.addInitScript(() => {
    const w = window as unknown as Record<string, unknown>;
    const sent: unknown[] = [];
    w.__sent = sent;
    w.hermesCanvasHost = { postMessage: (s: string) => sent.push(JSON.parse(s)), onmessage: null };
  });
  await page.goto(`${ORIGIN}/mock_studio/index.html?channel=${CHANNEL}`);
  await page.waitForFunction(() => ((window as unknown as { __sent: { type: string }[] }).__sent ?? []).some((m) => m.type === 'ready'));
  return { refused, errors };
}

async function deliver(page: Page, message: Record<string, unknown>): Promise<void> {
  await page.evaluate(
    ([m, channel]) => {
      const host = (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost;
      host.onmessage({ data: JSON.stringify({ v: 1, channel, ...(m as object) }) });
    },
    [message, CHANNEL] as const,
  );
}

const sent = (page: Page) => page.evaluate(() => (window as unknown as { __sent: Sent }).__sent);

async function render(page: Page, appearance: keyof typeof APPEARANCES = 'light', name = 'coordinator_threads', revision = 1) {
  const { tree, rules } = fixture(name);
  const { theme, accent } = APPEARANCES[appearance];
  await deliver(page, {
    type: 'render', surface_id: 's_1', revision, tree, rules, accent,
    view: { pack: 'android-m3e', state: 'populated', width_class: 'compact', theme },
  });
}

const artboard = (packs = PACKS) => ({ type: 'artboard', surface_id: 's_1', on: true, packs, states: STATES, labels: LABELS });

/** Waits until every built frame's pack stylesheet has loaded (two frames after the last build). */
async function settled(page: Page, built: number): Promise<void> {
  await expect(page.locator('.board-cell[data-built]')).toHaveCount(built);
  await page.evaluate(() => new Promise((r) => requestAnimationFrame(() => requestAnimationFrame(r))));
}

test('draws 16 frames in one page under the header CSP, and records the cost', async ({ page }) => {
  const { refused, errors } = await open(page);
  await render(page);
  const cdp = await page.context().newCDPSession(page);
  await cdp.send('Performance.enable');
  await cdp.send('HeapProfiler.collectGarbage');
  const heap = async () => {
    const { metrics } = await cdp.send('Performance.getMetrics');
    const get = (name: string) => metrics.find((m) => m.name === name)?.value ?? 0;
    return { heap: get('JSHeapUsedSize'), nodes: get('Nodes') };
  };
  const before = await heap();
  const started = await page.evaluate(() => performance.now());
  await deliver(page, artboard());
  await expect(page.locator('.board-cell[data-built]')).toHaveCount(16);
  // Drawn: every frame's mock has a box, after layout.
  const elapsed = await page.evaluate(
    (t0) => new Promise<number>((r) => requestAnimationFrame(() => requestAnimationFrame(() => r(performance.now() - t0)))),
    started,
  );
  await cdp.send('HeapProfiler.collectGarbage');
  const after = await heap();
  const cost = { ms: Math.round(elapsed), heapMiB: +((after.heap - before.heap) / 1048576).toFixed(2), nodes: after.nodes - before.nodes };
  test.info().annotations.push({ type: 'artboard-16-frames', description: JSON.stringify(cost) });
  console.log(`artboard 16 frames: ${JSON.stringify(cost)}`);

  expect(await page.locator('iframe, frame, object, embed').count()).toBe(0);
  expect(await page.locator('.board-cell')).toHaveCount(16);
  await expect(page.locator('[data-frame="error|web-saas"] .board-caption')).toHaveText('Error · Web');
  // Generous bounds: a sanity check, not a benchmark (the numbers are in the annotation).
  expect(cost.ms).toBeLessThan(5000);
  expect(cost.heapMiB).toBeLessThan(64);
  expect(refused).toEqual([]);
  expect(errors).toEqual([]);
});

test('a tap in Comment mode picks a part and names its frame; a drag picks nothing', async ({ page }) => {
  await open(page);
  await render(page);
  await deliver(page, artboard(['android-m3e', 'ios-26']));
  await settled(page, 8);
  await deliver(page, { type: 'comment_mode', surface_id: 's_1', on: true });
  const box = (await page.locator('[data-frame="error|ios-26"] .board-mock').boundingBox())!;
  // The top bar of the frame, a little in from its left edge.
  await page.mouse.click(box.x + box.width * 0.3, box.y + box.height * 0.04);
  const pick = (await sent(page)).filter((m) => m.type === 'pick').at(-1);
  expect(pick).toMatchObject({ surface_id: 's_1', frame: { state: 'error', pack: 'ios-26' } });
  expect(typeof pick?.mid).toBe('string');

  const picks = (await sent(page)).filter((m) => m.type === 'pick').length;
  await page.mouse.move(box.x + 20, box.y + 40);
  await page.mouse.down();
  await page.mouse.move(box.x + 120, box.y + 140, { steps: 5 });
  await page.mouse.up();
  expect((await sent(page)).filter((m) => m.type === 'pick')).toHaveLength(picks);
});

test('zoomed in, a new revision builds only the frames near the viewport', async ({ page }) => {
  await open(page);
  await render(page);
  await deliver(page, artboard());
  await settled(page, 16);
  // Double-click the first frame: 100% there.
  const box = (await page.locator('[data-frame="populated|android-m3e"] .board-mock').boundingBox())!;
  await page.mouse.dblclick(box.x + 10, box.y + 10);
  await render(page, 'light', 'astro_sequencer_hud', 2);
  const built = await page.locator('.board-cell[data-built]').count();
  expect(built).toBeGreaterThan(0);
  expect(built).toBeLessThan(16);
});

for (const appearance of Object.keys(APPEARANCES) as (keyof typeof APPEARANCES)[]) {
  test(`artboard golden ${appearance}`, async ({ page }) => {
    const { refused, errors } = await open(page);
    await render(page, appearance);
    await deliver(page, artboard());
    await settled(page, 16);
    // Pins on two frames: one placed by its frame, one with none (first frame showing its part).
    await deliver(page, {
      type: 'pins', surface_id: 's_1', pins: [
        { n: 1, mid: 'title', status: 'unsent', frame: { state: 'error', pack: 'ios-26' } },
        { n: 2, mid: 'empty_title', status: 'done' },
      ],
    });
    await expect(page).toHaveScreenshot(`artboard-${appearance}.png`);
    expect(refused).toEqual([]);
    expect(errors).toEqual([]);
  });
}
