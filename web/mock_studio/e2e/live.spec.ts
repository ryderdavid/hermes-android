// The live Studio page over a stand-in bridge, under the header CSP: states
// filter by CSS, loading is derived, Comment mode picks the nearest part,
// and no markup sink or network request is used.
import { expect, test, type Page } from '@playwright/test';
import { ORIGIN, fixture, serveBundle } from './serve';

const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';

async function open(page: Page): Promise<string[]> {
  const refused = await serveBundle(page);
  await page.addInitScript(() => {
    const w = window as unknown as Record<string, unknown>;
    const sent: unknown[] = [];
    w.__sent = sent;
    w.hermesCanvasHost = { postMessage: (s: string) => sent.push(JSON.parse(s)), onmessage: null };
  });
  await page.setViewportSize({ width: 412, height: 892 });
  await page.goto(`${ORIGIN}/mock_studio/index.html?channel=${CHANNEL}`);
  await page.waitForFunction(() => ((window as unknown as { __sent: { type: string }[] }).__sent ?? []).some((m) => m.type === 'ready'));
  return refused;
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

const sent = (page: Page) => page.evaluate(() => (window as unknown as { __sent: Record<string, unknown>[] }).__sent);

function render(tree: unknown, rules: unknown, state = 'populated') {
  return { type: 'render', surface_id: 's_1', revision: 1, tree, rules, view: { pack: 'android-m3e', state, width_class: 'compact', theme: 'light' } };
}

test('states are filtered and loading is derived', async ({ page }) => {
  await open(page);
  const tree = [
    { tag: 'h1', attrs: { 'data-mid': 'title' }, children: ['Filter wheel'] },
    { tag: 'ul', attrs: { class: 'pk-list', 'data-state': 'populated', 'data-mid': 'list' }, children: [
      { tag: 'li', attrs: { class: 'pk-row', 'data-mid': 'row' }, children: ['<img src=x onerror=alert(1)>'] },
    ] },
    { tag: 'p', attrs: { 'data-state': 'empty', 'data-mid': 'empty' }, children: ['No filters'] },
  ];
  await deliver(page, render(tree, [{ selector: '.pk-row', declarations: [['color', 'rgb(1, 2, 3)']] }]));
  // The pick is the probe: tap the row in Comment mode and read the label back.
  await deliver(page, { type: 'comment_mode', surface_id: 's_1', on: true });
  await page.mouse.click(100, 60);
  const pick = (await sent(page)).find((m) => m.type === 'pick');
  expect(pick).toMatchObject({ mid: 'row', label: '<img src=x onerror=alert(1)>' });

  await deliver(page, { type: 'view', surface_id: 's_1', pack: 'android-m3e', state: 'empty', width_class: 'compact', theme: 'light' });
  const emptyParts = (await sent(page)).filter((m) => m.type === 'rendered').pop()!.parts as { mid: string }[];
  expect(emptyParts.map((p) => p.mid)).toEqual(['title', 'empty']);
  // The pack hides the populated list: the same point now lands on the empty text.
  await page.mouse.click(100, 50);
  expect((await sent(page)).filter((m) => m.type === 'pick').at(-1)).toMatchObject({ mid: 'empty' });

  await deliver(page, { type: 'view', surface_id: 's_1', pack: 'android-m3e', state: 'loading', width_class: 'compact', theme: 'light' });
  await page.mouse.click(100, 60);
  const picks = (await sent(page)).filter((m) => m.type === 'pick');
  expect(picks.at(-1)).toMatchObject({ mid: 'row' });
  const box = picks.at(-1)!.box as { w: number; h: number };
  expect(box.w).toBeGreaterThan(100);
});

test('the page keeps to its policy', async ({ page }) => {
  const violations: string[] = [];
  page.on('console', (m) => m.type() === 'error' && !m.text().includes("directive 'webrtc'") && violations.push(m.text()));
  const refused = await open(page);
  const { tree, rules } = fixture('coordinator_threads');
  await deliver(page, render(tree, rules));
  await expect.poll(async () => (await sent(page)).some((m) => m.type === 'rendered')).toBe(true);
  const rendered = (await sent(page)).find((m) => m.type === 'rendered')!;
  expect(rendered.path).toBe('adopted');
  expect(refused).toEqual([]);
  expect(violations).toEqual([]);
  expect(await page.evaluate(() => document.querySelectorAll('img, script:not([src])').length)).toBe(0);
});
