import { expect, test } from '@playwright/test';

// A diagram the app converted into canvas elements (openspec
// hermes-catalog-v1-1 C3-D8) is laid out once by the bundled dagre, inside
// the built page and under its content security policy.

interface Msg {
  type: string;
  [key: string]: unknown;
}

/** 60 marked nodes in the app's fallback grid, a binary tree of edges and one group. */
function convertedDiagram(count: number) {
  const mark = { hermes_layout: 'down' };
  const elements: Record<string, unknown>[] = [
    { id: 'g_core', kind: 'group', label: 'Core', x: 0, y: 0, w: 360, h: 260, data: { ...mark } },
  ];
  for (let i = 0; i < count; i++) {
    elements.push({
      id: `n${i}`,
      kind: 'node',
      label: `Stage ${i}`,
      x: (i % 10) * 200,
      y: Math.floor(i / 10) * 104,
      w: 160,
      h: 64,
      data: { ...mark },
      ...(i >= 3 && i < 7 ? { parent: 'g_core' } : {}),
    });
  }
  for (let i = 1; i < count; i++) {
    elements.push({ id: `e${i}`, kind: 'edge', label: '', source: `n${Math.floor((i - 1) / 2)}`, target: `n${i}` });
  }
  return { schema: 1, elements };
}

test('lays out a 60-node diagram in under 250 ms and saves it as one edit', async ({ page }) => {
  const problems: string[] = [];
  page.on('console', (m) => {
    if (m.type() === 'error') problems.push(m.text());
  });
  page.on('pageerror', (e) => problems.push(String(e)));
  await page.goto('/dev/host.html?src=/canvas/index.html&autoinit=0');
  await expect(page.locator('#status')).toContainText('ready:');
  const frame = page.mainFrame().childFrames()[0];
  if (!frame) throw new Error('canvas frame not found');
  const theme = await page.evaluate(() => fetch('/fixtures/sample-theme.json').then((r) => r.json()));

  await page.evaluate(
    ({ document, theme }) =>
      (window as unknown as { hermesDevHost: { send: (body: unknown) => void } }).hermesDevHost.send({
        type: 'init',
        document,
        facts: {},
        revision: 2,
        mode: 'edit',
        theme: theme.light,
        images: {},
      }),
    { document: convertedDiagram(60), theme },
  );

  await expect(frame.locator('.react-flow__node')).toHaveCount(61);
  const took = await frame.evaluate(() => performance.getEntriesByName('hermes-diagram-layout').map((e) => e.duration));
  expect(took).toHaveLength(1);
  console.log(`dagre layout of 60 nodes: ${took[0]?.toFixed(1)} ms`);
  expect(took[0]).toBeLessThan(250);

  // The positions go to the app as the owner's own edit: 61 updates, in
  // batches of at most 200 operations, each removing the mark.
  await expect
    .poll(() =>
      page.evaluate(
        () =>
          (window as unknown as { hermesDevHost: { received: Msg[] } }).hermesDevHost.received.filter((m) => m.type === 'ops')
            .length,
      ),
    )
    .toBe(1);
  const batch = await page.evaluate(
    () =>
      (window as unknown as { hermesDevHost: { received: Msg[] } }).hermesDevHost.received.find((m) => m.type === 'ops')
        ?.ops as { op: string; id: string; patch: Record<string, unknown> }[],
  );
  expect(batch).toHaveLength(61);
  expect(batch.every((op) => op.op === 'update' && op.patch.data === null)).toBe(true);

  // Drawn where the layout put them: the tree flows down.
  const top = await frame.locator('.react-flow__node[data-id="n0"]').boundingBox();
  const child = await frame.locator('.react-flow__node[data-id="n1"]').boundingBox();
  if (!top || !child) throw new Error('nodes have no box');
  expect(child.y).toBeGreaterThan(top.y + top.height);
  expect(problems).toEqual([]);
});
