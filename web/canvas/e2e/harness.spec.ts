import { type Frame, type Page, expect, test } from '@playwright/test';

interface Msg {
  type: string;
  [key: string]: unknown;
}

async function open(page: Page, query = ''): Promise<{ frame: Frame; problems: string[] }> {
  const problems: string[] = [];
  page.on('console', (m) => {
    if (m.type() === 'error') problems.push(m.text());
  });
  page.on('pageerror', (e) => problems.push(String(e)));
  await page.goto(`/dev/host.html?src=/canvas/index.html${query}`);
  await expect(page.locator('#status')).toContainText('ready:');
  const frame = page.mainFrame().childFrames()[0];
  if (!frame) throw new Error('canvas frame not found');
  return { frame, problems };
}

function received(page: Page, type: string): Promise<Msg[]> {
  return page.evaluate(
    (t) => (window as unknown as { hermesDevHost: { received: Msg[] } }).hermesDevHost.received.filter((m) => m.type === t),
    type,
  );
}

test('reaches ready and draws the sample document with no CSP or script errors', async ({ page }) => {
  const { frame, problems } = await open(page);
  const ready = await received(page, 'ready');
  expect(ready).toHaveLength(1);
  expect(ready[0]?.engine).toBe('reactflow');
  await expect(frame.locator('.hc-app[data-editing="true"]')).toHaveCount(1);
  await expect(frame.locator('.react-flow__node')).toHaveCount(12);
  await expect(frame.locator('.react-flow__edge')).toHaveCount(4);
  await expect(frame.getByText('unknown: stroke')).toBeVisible();
  await expect(frame.getByTestId('stale-chip')).toHaveCount(2);
  await expect(frame.locator('.react-flow__attribution')).toBeVisible();
  await expect(frame.getByTestId('summary')).toContainText('12 elements, 4 connections');
  expect(problems).toEqual([]);
});

test('adding a node sends one ops batch and the ack clears it', async ({ page }) => {
  const { frame } = await open(page);
  await frame.getByRole('button', { name: 'Add node' }).tap();
  await expect(frame.locator('.react-flow__node')).toHaveCount(13);
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const ops = (await received(page, 'ops'))[0];
  expect(ops?.local_seq).toBe(1);
  expect(ops?.base_revision).toBe(4);
  expect((ops?.ops as { op: string }[])[0]?.op).toBe('create');
});

test('dragging a node sends one update at the end', async ({ page }) => {
  const { frame } = await open(page);
  const node = frame.locator('.react-flow__node[data-id="t_reminder"]');
  const box = await node.boundingBox();
  if (!box) throw new Error('node has no box');
  await page.mouse.move(box.x + 20, box.y + 20);
  await page.mouse.down();
  for (let i = 1; i <= 8; i++) await page.mouse.move(box.x + 20 + i * 10, box.y + 20 + i * 5);
  await page.mouse.up();
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const batch = (await received(page, 'ops'))[0]?.ops as { op: string; id: string; patch: Record<string, number> }[];
  expect(batch).toHaveLength(1);
  expect(batch[0]?.op).toBe('update');
  expect(batch[0]?.id).toBe('t_reminder');
  expect(batch[0]?.patch.x).toBeGreaterThan(600);
});

test('read mode hides editing', async ({ page }) => {
  const { frame } = await open(page, '&mode=read');
  await expect(frame.locator('.hc-app[data-editing="false"]')).toHaveCount(1);
  await expect(frame.getByRole('button', { name: 'Add node' })).toHaveCount(0);
  const node = frame.locator('.react-flow__node[data-id="t_reminder"]');
  const box = await node.boundingBox();
  if (!box) throw new Error('node has no box');
  await page.mouse.move(box.x + 20, box.y + 20);
  await page.mouse.down();
  await page.mouse.move(box.x + 120, box.y + 80, { steps: 5 });
  await page.mouse.up();
  await page.waitForTimeout(600);
  expect(await received(page, 'ops')).toHaveLength(0);
});

test('markup in a label is shown as text and never runs', async ({ page }) => {
  const { frame, problems } = await open(page);
  await page.evaluate(() => {
    (window as unknown as { hermesDevHost: { send: (m: unknown) => void } }).hermesDevHost.send({
      type: 'apply',
      revision: 5,
      ops: [
        {
          op: 'create',
          element: { id: 'n_xss', kind: 'node', label: '<img src=x onerror="window.__pwned=1"><script>window.__pwned=1</script>', x: 0, y: 600, w: 300, h: 60 },
        },
      ],
    });
  });
  await expect(frame.locator('.react-flow__node[data-id="n_xss"]')).toContainText('<img src=x');
  expect(await frame.locator('.react-flow__node[data-id="n_xss"] img').count()).toBe(0);
  expect(await frame.evaluate(() => (window as unknown as { __pwned?: number }).__pwned)).toBeUndefined();
  expect(problems).toEqual([]);
});

test('export replies with a bounded PNG', async ({ page }) => {
  await open(page);
  await page.getByRole('button', { name: 'export_request' }).click();
  await expect.poll(async () => (await received(page, 'export_result')).length).toBe(1);
  const url = String((await received(page, 'export_result'))[0]?.png_data_url);
  expect(url.startsWith('data:image/png;base64,')).toBe(true);
  const size = await page.evaluate(
    (u) =>
      new Promise<{ w: number; h: number }>((resolve) => {
        const img = new Image();
        img.onload = () => resolve({ w: img.naturalWidth, h: img.naturalHeight });
        img.src = u;
      }),
    url,
  );
  expect(Math.max(size.w, size.h)).toBeLessThanOrEqual(2048);
  expect(Math.min(size.w, size.h)).toBeGreaterThan(100);
});

test('the list engine draws the same document', async ({ page }) => {
  const { frame, problems } = await open(page, '&engine=list');
  expect((await received(page, 'ready'))[0]?.engine).toBe('list');
  await expect(frame.getByTestId('list-engine')).toBeVisible();
  await expect(frame.locator('ul[aria-label="Elements"] > li')).toHaveCount(12);
  await expect(frame.locator('ul[aria-label="Connections"] > li')).toHaveCount(4);
  await expect(frame.locator('.hc-app[data-editing="false"]')).toHaveCount(1);
  expect(problems).toEqual([]);
});

test('messages for another channel, version or type change nothing', async ({ page }) => {
  const { frame } = await open(page);
  await page.getByRole('button', { name: 'wrong channel' }).click();
  await page.getByRole('button', { name: 'wrong v' }).click();
  await page.getByRole('button', { name: 'unknown type' }).click();
  await page.waitForTimeout(300);
  await expect(frame.locator('.hc-app[data-editing="true"]')).toHaveCount(1);
});

test('tapping a connect handle and then another element creates one edge', async ({ page }) => {
  const { frame } = await open(page);
  await frame.locator('.react-flow__node[data-id="t_reminder"] .hc-handle').tap();
  await expect(frame.getByText('Tap or drop on another element to connect')).toBeVisible();
  await frame.locator('.react-flow__node[data-id="s_scribble"]').tap();
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const batch = (await received(page, 'ops'))[0]?.ops as Record<string, unknown>[];
  expect(batch).toHaveLength(1);
  expect(batch[0]).toMatchObject({ op: 'connect', source: 't_reminder', target: 's_scribble' });
  await expect(frame.locator('.react-flow__edge')).toHaveCount(5);
});

test('dragging the resize grip sends one update with the new size', async ({ page }) => {
  const { frame } = await open(page);
  await frame.locator('.react-flow__node[data-id="t_reminder"]').tap();
  const grip = frame.locator('.react-flow__node[data-id="t_reminder"] .hc-resize');
  const box = await grip.boundingBox();
  if (!box) throw new Error('no resize grip');
  expect(box.width).toBeGreaterThanOrEqual(44);
  expect(box.height).toBeGreaterThanOrEqual(44);
  const cx = box.x + box.width / 2;
  const cy = box.y + box.height / 2;
  await page.mouse.move(cx, cy);
  await page.mouse.down();
  await page.mouse.move(cx + 40, cy + 30, { steps: 6 });
  await page.mouse.up();
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const batch = (await received(page, 'ops'))[0]?.ops as { op: string; id: string; patch: Record<string, number> }[];
  expect(batch).toHaveLength(1);
  expect(batch[0]?.id).toBe('t_reminder');
  expect(batch[0]?.patch.w).toBeGreaterThan(180);
  expect(batch[0]?.patch.h).toBeGreaterThan(100);
  expect(batch[0]?.patch.x).toBeUndefined();
});

test('dragging a group moves its children with it, in one batch', async ({ page }) => {
  const { frame } = await open(page);
  const label = frame.locator('.react-flow__node[data-id="g_plan"] .hc-group-label');
  const box = await label.boundingBox();
  if (!box) throw new Error('no group');
  await page.mouse.move(box.x + 10, box.y + 8);
  await page.mouse.down();
  await page.mouse.move(box.x + 10, box.y - 52, { steps: 6 });
  await page.mouse.up();
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const batch = (await received(page, 'ops'))[0]?.ops as { op: string; id: string; patch: Record<string, number> }[];
  expect(batch.map((op) => op.id).sort()).toEqual(['g_plan', 'n_check', 'n_fix', 'n_ship', 'n_start']);
  expect(batch.every((op) => op.op === 'update' && Object.keys(op.patch).join() === 'y')).toBe(true);
});

test('touch targets are at least 44 CSS pixels at the opening zoom', async ({ page }) => {
  const { frame } = await open(page);
  await frame.locator('.react-flow__node[data-id="c_thread"]').tap();
  const sizes = await frame.evaluate(() => {
    const box = (el: Element) => {
      const r = el.getBoundingClientRect();
      return [el.textContent ?? '', Math.round(r.width), Math.round(r.height)] as const;
    };
    const handle = document.querySelector('.hc-handle');
    const after = handle ? getComputedStyle(handle, '::after') : null;
    const zoom = Number(new DOMMatrixReadOnly(getComputedStyle(document.querySelector('.react-flow__viewport') as Element).transform).a);
    return {
      bars: [...document.querySelectorAll('.hc-float button, .hc-fit-slot button')].map(box),
      handle: after ? [parseFloat(after.width) * zoom, parseFloat(after.height) * zoom] : [0, 0],
      zoom,
    };
  });
  // A live card selected: its action mode (openspec android-canvas-chat-drawer).
  expect(sizes.bars.length).toBeGreaterThanOrEqual(8);
  for (const [name, w, h] of sizes.bars) {
    expect(w, name).toBeGreaterThanOrEqual(44);
    expect(h, name).toBeGreaterThanOrEqual(44);
  }
  expect(sizes.zoom).toBeLessThan(1);
  expect(Math.round(sizes.handle[0] ?? 0)).toBeGreaterThanOrEqual(44);
  expect(Math.round(sizes.handle[1] ?? 0)).toBeGreaterThanOrEqual(44);
  // A selected card's actions are also in the selection bar, at full size.
  await frame.getByRole('button', { name: 'Ask about this card' }).tap();
  await expect.poll(async () => (await received(page, 'action')).length).toBe(1);
  expect((await received(page, 'action'))[0]).toMatchObject({ name: 'ask_about', element_id: 'c_thread' });
});

test('works top-level through an injected hermesCanvasHost object, with no CSP violation', async ({ page, request }) => {
  await page.addInitScript(() => {
    const out: Record<string, unknown>[] = [];
    const w = window as unknown as Record<string, unknown>;
    w.__out = out;
    w.hermesCanvasHost = { postMessage: (text: string) => out.push(JSON.parse(text) as Record<string, unknown>), onmessage: null };
    document.addEventListener('securitypolicyviolation', (e) => out.push({ type: 'CSP', directive: e.violatedDirective }));
  });
  const requests: string[] = [];
  page.on('request', (r) => requests.push(new URL(r.url()).pathname));
  await page.goto('/canvas/index.html?channel=chan-A1');
  const out = () => page.evaluate(() => (window as unknown as { __out: Record<string, unknown>[] }).__out);
  await expect.poll(async () => (await out()).map((m) => m.type)).toEqual(['ready']);
  expect((await out())[0]).toMatchObject({ v: 1, channel: 'chan-A1', type: 'ready', engine: 'reactflow' });

  const fixture = async (name: string) => (await request.get(`/fixtures/${name}.json`)).json() as Promise<Record<string, unknown>>;
  const [document_, facts, theme, images] = await Promise.all([
    fixture('sample-document'),
    fixture('sample-facts'),
    fixture('sample-theme'),
    fixture('sample-images'),
  ]);
  const send = (body: Record<string, unknown>, channel = 'chan-A1') =>
    page.evaluate(
      (text) => (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost.onmessage({ data: text }),
      JSON.stringify({ v: 1, channel, ...body }),
    );
  const init = { type: 'init', document: document_, facts, revision: 4, mode: 'edit', theme: theme.dark, images: { img_shot_1: images.img_shot_1 } };
  await send(init, 'chan-OTHER');
  await expect(page.locator('.hc-app[data-editing="true"]')).toHaveCount(0);
  await send(init);
  await expect(page.locator('.hc-app[data-editing="true"]')).toHaveCount(1);
  await expect(page.locator('.react-flow__node')).toHaveCount(12);
  expect(await page.evaluate(() => getComputedStyle(document.documentElement).getPropertyValue('--c-primary'))).toBe('#cfbdfe');
  expect(await page.evaluate(() => getComputedStyle(document.body).backgroundColor)).toBe('rgb(0, 0, 0)');
  await page.getByRole('button', { name: 'Add note' }).tap();
  await expect.poll(async () => (await out()).filter((m) => m.type === 'ops').length).toBe(1);
  // An export under the same policy: a data URL, and still no violation.
  await send({ type: 'export_request', id: 'x1' });
  await expect.poll(async () => (await out()).filter((m) => m.type === 'export_result').length).toBe(1);
  expect(String((await out()).find((m) => m.type === 'export_result')?.png_data_url).startsWith('data:image/png;base64,')).toBe(true);
  expect((await out()).filter((m) => m.type === 'CSP')).toEqual([]);

  // Trusted Types is enforced with no policy allowed: markup cannot be
  // written as a string, and no policy can be created to get round that.
  const probes = await page.evaluate(() => {
    const result: Record<string, string> = {};
    const attempt = (name: string, run: () => void) => {
      try {
        run();
        result[name] = 'allowed';
      } catch (err) {
        result[name] = err instanceof Error ? err.name : 'thrown';
      }
    };
    const div = document.createElement('div');
    const sink = 'inner' + 'HTML';
    attempt('markup', () => void ((div as unknown as Record<string, string>)[sink] = '<b>x</b>'));
    attempt('policy', () =>
      void (window as unknown as { trustedTypes: { createPolicy: (n: string, r: object) => unknown } }).trustedTypes.createPolicy('p', {
        createHTML: (t: string) => t,
      }),
    );
    attempt('default_policy', () =>
      void (window as unknown as { trustedTypes: { createPolicy: (n: string, r: object) => unknown } }).trustedTypes.createPolicy('default', {
        createHTML: (t: string) => t,
      }),
    );
    return result;
  });
  expect(probes).toEqual({ markup: 'TypeError', policy: 'TypeError', default_policy: 'TypeError' });
  // Those probes are the only violations there have been (each is reported
  // once per policy: the response header and the page's own meta tag).
  expect([...new Set((await out()).filter((m) => m.type === 'CSP').map((m) => m.directive))].sort()).toEqual([
    'require-trusted-types-for',
    'trusted-types',
  ]);
  // The page asked for its own three files and nothing else.
  expect(requests.sort()).toEqual(['/canvas/canvas.css', '/canvas/canvas.js', '/canvas/index.html']);
});

test('a viewport hint moves the view and is not echoed back', async ({ page }) => {
  const { frame } = await open(page);
  await page.waitForTimeout(500);
  const before = (await received(page, 'viewport')).length;
  await page.getByRole('button', { name: 'hint viewport' }).click();
  await expect
    .poll(() => frame.evaluate(() => (document.querySelector('.react-flow__viewport') as HTMLElement).style.transform))
    .toBe('translate(0px, 0px) scale(1)');
  await page.waitForTimeout(600);
  expect((await received(page, 'viewport')).length).toBe(before);
});

test('real touch input: a finger drags a node, two fingers zoom, and only the drag is an operation', async ({ page }) => {
  const { frame } = await open(page);
  const cdp = await page.context().newCDPSession(page);
  const touch = (type: string, points: { x: number; y: number; id: number }[]) =>
    cdp.send('Input.dispatchTouchEvent', {
      type: type as 'touchStart',
      touchPoints: points.map((p) => ({ x: Math.round(p.x), y: Math.round(p.y), id: p.id })),
    });
  const zoomOf = () =>
    frame.evaluate(() => new DOMMatrixReadOnly(getComputedStyle(document.querySelector('.react-flow__viewport') as Element).transform).a);

  // One finger on a node: move.
  const box = await frame.locator('.react-flow__node[data-id="t_reminder"]').boundingBox();
  if (!box) throw new Error('no node');
  const sx = box.x + 30;
  const sy = box.y + 25;
  await touch('touchStart', [{ x: sx, y: sy, id: 1 }]);
  for (let i = 1; i <= 8; i++) await touch('touchMove', [{ x: sx + i * 8, y: sy + i * 6, id: 1 }]);
  await touch('touchEnd', []);
  await expect.poll(async () => (await received(page, 'ops')).length).toBe(1);
  const batch = (await received(page, 'ops'))[0]?.ops as { op: string; id: string; patch: Record<string, number> }[];
  expect(batch).toHaveLength(1);
  expect(batch[0]).toMatchObject({ op: 'update', id: 't_reminder' });
  expect(batch[0]?.patch.x).toBeGreaterThan(600);
  expect(batch[0]?.patch.y).toBeGreaterThan(20);

  // Two fingers on empty canvas: pinch out to zoom in.
  const pane = await frame.locator('.react-flow__pane').boundingBox();
  if (!pane) throw new Error('no pane');
  const cx = pane.x + pane.width / 2;
  const cy = pane.y + 60;
  const zoomBefore = await zoomOf();
  await touch('touchStart', [
    { x: cx - 30, y: cy, id: 1 },
    { x: cx + 30, y: cy, id: 2 },
  ]);
  for (let i = 1; i <= 8; i++) {
    await touch('touchMove', [
      { x: cx - 30 - i * 10, y: cy, id: 1 },
      { x: cx + 30 + i * 10, y: cy, id: 2 },
    ]);
  }
  await touch('touchEnd', []);
  await expect.poll(zoomOf).toBeGreaterThan(zoomBefore * 1.5);
  await page.waitForTimeout(600);
  expect(await received(page, 'ops')).toHaveLength(1);
  expect((await received(page, 'viewport')).length).toBeGreaterThanOrEqual(1);
});

test('real touch input: two fingers zoom where they land on elements, move nothing, and report one viewport', async ({ page }) => {
  // Found on the emulator with real two-finger input: elements are `nopan`
  // so they can be dragged, and React Flow's own pinch ignored any finger
  // that started on one. A canvas full of elements could not be zoomed.
  const { frame } = await open(page);
  const cdp = await page.context().newCDPSession(page);
  const touch = (type: string, points: { x: number; y: number; id: number }[]) =>
    cdp.send('Input.dispatchTouchEvent', {
      type: type as 'touchStart',
      touchPoints: points.map((p) => ({ x: Math.round(p.x), y: Math.round(p.y), id: p.id })),
    });
  const zoomOf = () =>
    frame.evaluate(() => new DOMMatrixReadOnly(getComputedStyle(document.querySelector('.react-flow__viewport') as Element).transform).a);
  await page.waitForTimeout(500);
  const viewportsBefore = (await received(page, 'viewport')).length;

  // First finger on a node, second finger on the group around it.
  const node = await frame.locator('.react-flow__node[data-id="n_check"]').boundingBox();
  const group = await frame.locator('.react-flow__node[data-id="g_plan"]').boundingBox();
  if (!node || !group) throw new Error('no node');
  const a = { x: node.x + node.width / 2, y: node.y + node.height / 2 };
  const b = { x: group.x + 12, y: group.y + group.height - 12 };
  const zoomBefore = await zoomOf();
  await touch('touchStart', [{ ...a, id: 1 }]);
  await touch('touchStart', [{ ...a, id: 1 }, { ...b, id: 2 }]);
  for (let i = 1; i <= 8; i++) {
    const s = 1 + i * 0.12;
    const mx = (a.x + b.x) / 2;
    const my = (a.y + b.y) / 2;
    await touch('touchMove', [
      { x: mx + (a.x - mx) * s, y: my + (a.y - my) * s, id: 1 },
      { x: mx + (b.x - mx) * s, y: my + (b.y - my) * s, id: 2 },
    ]);
  }
  await touch('touchEnd', []);
  await expect.poll(zoomOf).toBeGreaterThan(zoomBefore * 1.5);
  await page.waitForTimeout(600);
  // Neither element was dragged, and the pinch is one viewport report.
  expect(await received(page, 'ops')).toHaveLength(0);
  expect((await received(page, 'viewport')).length).toBe(viewportsBefore + 1);

  // Pinch in with both fingers on the group: zooms out.
  const g2 = await frame.locator('.react-flow__node[data-id="g_plan"]').boundingBox();
  if (!g2) throw new Error('no group');
  const cx = g2.x + Math.min(g2.width, 600) / 2;
  const cy = g2.y + Math.min(g2.height, 400) / 2;
  const zoomMid = await zoomOf();
  await touch('touchStart', [{ x: cx - 120, y: cy, id: 3 }, { x: cx + 120, y: cy, id: 4 }]);
  for (let i = 1; i <= 8; i++) {
    await touch('touchMove', [{ x: cx - 120 + i * 12, y: cy, id: 3 }, { x: cx + 120 - i * 12, y: cy, id: 4 }]);
  }
  await touch('touchEnd', []);
  await expect.poll(zoomOf).toBeLessThan(zoomMid * 0.8);
  await page.waitForTimeout(600);
  expect(await received(page, 'ops')).toHaveLength(0);

  // One finger on empty canvas still pans afterwards (no stuck gesture).
  const pane = await frame.locator('.react-flow__pane').boundingBox();
  if (!pane) throw new Error('no pane');
  const before = await frame.evaluate(() => getComputedStyle(document.querySelector('.react-flow__viewport') as Element).transform);
  // Below Fit, which floats at the top end.
  const px = pane.x + pane.width - 40;
  const py = pane.y + 90;
  await touch('touchStart', [{ x: px, y: py, id: 5 }]);
  for (let i = 1; i <= 8; i++) await touch('touchMove', [{ x: px - i * 10, y: py + i * 6, id: 5 }]);
  await touch('touchEnd', []);
  await expect
    .poll(() => frame.evaluate(() => getComputedStyle(document.querySelector('.react-flow__viewport') as Element).transform))
    .not.toBe(before);
});

test('at 360 CSS pixels every toolbar and selection button is whole and can be tapped', async ({ page, request }) => {
  await page.setViewportSize({ width: 360, height: 740 });
  await page.addInitScript(() => {
    const out: Record<string, unknown>[] = [];
    const w = window as unknown as Record<string, unknown>;
    w.__out = out;
    w.hermesCanvasHost = { postMessage: (text: string) => out.push(JSON.parse(text) as Record<string, unknown>), onmessage: null };
  });
  await page.goto('/canvas/index.html?channel=chan-A1');
  const out = () => page.evaluate(() => (window as unknown as { __out: Record<string, unknown>[] }).__out);
  await expect.poll(async () => (await out()).map((m) => m.type)).toEqual(['ready']);
  const fixture = async (name: string) => (await request.get(`/fixtures/${name}.json`)).json() as Promise<Record<string, unknown>>;
  const [document_, facts, theme] = await Promise.all([fixture('sample-document'), fixture('sample-facts'), fixture('sample-theme')]);
  const send = (body: Record<string, unknown>) =>
    page.evaluate(
      (text) => (window as unknown as { hermesCanvasHost: { onmessage: (e: { data: string }) => void } }).hermesCanvasHost.onmessage({ data: text }),
      JSON.stringify({ v: 1, channel: 'chan-A1', ...body }),
    );
  await send({ type: 'init', document: document_, facts, revision: 4, mode: 'edit', theme: theme.dark, images: {} });
  await expect(page.locator('.hc-app[data-editing="true"]')).toHaveCount(1);
  // A live card selected: the selection bar is at its longest.
  await send({ type: 'hint', select: ['c_thread'] });
  await expect(page.getByRole('button', { name: 'Clear selection' })).toBeVisible();
  const report = await page.evaluate(() => {
    const width = window.innerWidth;
    return [...document.querySelectorAll('.hc-float button, .hc-fit-slot button')].map((el) => {
      const r = el.getBoundingClientRect();
      const at = (x: number, y: number) => document.elementFromPoint(x, y);
      return {
        name: el.getAttribute('aria-label') ?? el.textContent ?? '',
        inside: r.left >= 0 && r.right <= width && r.top >= 0 && r.bottom <= window.innerHeight,
        uncovered: [at(r.left + r.width / 2, r.top + r.height / 2), at(r.left + 8, r.top + 8), at(r.right - 8, r.bottom - 8)].every((c) => c === el),
      };
    });
  });
  expect(report.length).toBeGreaterThanOrEqual(8);
  expect(report.map((b) => b.name)).toEqual(expect.arrayContaining(['Clear selection', 'Select more than one', 'Show the whole canvas']));
  for (const button of report) {
    expect(button.inside, `${button.name} is inside the page`).toBe(true);
    expect(button.uncovered, `${button.name} is not covered`).toBe(true);
  }
  // The canvas keeps most of the page.
  const canvas = await page.locator('.react-flow').boundingBox();
  expect(canvas?.height ?? 0).toBeGreaterThan(400);
});
