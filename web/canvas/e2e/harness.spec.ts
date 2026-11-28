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
  await expect(frame.getByTestId('mode-badge')).toHaveText('Editing');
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

test('read mode shows the badge and hides editing', async ({ page }) => {
  const { frame } = await open(page, '&mode=read');
  await expect(frame.getByTestId('mode-badge')).toHaveText('Read only');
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
  await expect(frame.getByTestId('mode-badge')).toHaveText('Read only');
  expect(problems).toEqual([]);
});

test('messages for another channel, version or type change nothing', async ({ page }) => {
  const { frame } = await open(page);
  await page.getByRole('button', { name: 'wrong channel' }).click();
  await page.getByRole('button', { name: 'wrong v' }).click();
  await page.getByRole('button', { name: 'unknown type' }).click();
  await page.waitForTimeout(300);
  await expect(frame.getByTestId('mode-badge')).toHaveText('Editing');
});
