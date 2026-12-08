import { act, render } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { Controller } from '../src/app/controller';
import { LAYOUT_MARK, hasPendingLayout, layoutOps } from '../src/layout/diagram';
import { boxOf } from '../src/model/geometry';
import { applyOps } from '../src/model/ops';
import type { CanvasDocument, CanvasElement, DocOp } from '../src/model/types';
import { App } from '../src/ui/App';
import { initBody } from './fixtures';
import { makeController } from './helpers';

/**
 * A diagram as the app converts one (openspec hermes-catalog-v1-1 C3-D8):
 * nodes in a grid, every node and group marked, a binary tree of edges.
 */
function converted(count: number, options: { group?: number; direction?: 'down' | 'right' } = {}): CanvasDocument {
  const mark = { [LAYOUT_MARK]: options.direction ?? 'down' };
  const elements: CanvasElement[] = [];
  if (options.group) {
    elements.push({ id: 'g_core', kind: 'group', label: 'Core', x: 0, y: 0, w: 360, h: 260, data: { ...mark } });
  }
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
      ...(options.group && i < options.group ? { parent: 'g_core' } : {}),
    });
  }
  for (let i = 1; i < count; i++) {
    elements.push({ id: `e${i}`, kind: 'edge', label: '', source: `n${Math.floor((i - 1) / 2)}`, target: `n${i}` });
  }
  return { schema: 1, elements };
}

const apply = (doc: CanvasDocument, ops: DocOp[]): CanvasDocument => {
  const result = applyOps(doc, ops);
  if (!result.ok) throw new Error(result.error.message);
  return result.document;
};

const overlap = (a: CanvasElement, b: CanvasElement): boolean => {
  const p = boxOf(a);
  const q = boxOf(b);
  return p.x < q.x + q.w && q.x < p.x + p.w && p.y < q.y + q.h && q.y < p.y + p.h;
};

describe('diagram layout', () => {
  it('places every marked element once and removes the mark', () => {
    const doc = converted(60);
    expect(hasPendingLayout(doc)).toBe(true);
    const ops = layoutOps(doc);
    expect(ops).toHaveLength(60);
    const after = apply(doc, ops);
    expect(hasPendingLayout(after)).toBe(false);
    expect(layoutOps(after)).toEqual([]);
    const nodes = after.elements.filter((el) => el.kind === 'node');
    for (const node of nodes) expect(node.data).toBeUndefined();
    for (let i = 0; i < nodes.length; i++) {
      for (let j = i + 1; j < nodes.length; j++) {
        expect(overlap(nodes[i] as CanvasElement, nodes[j] as CanvasElement)).toBe(false);
      }
    }
  });

  it('flows down the layers: a child sits below its parent, or right of it', () => {
    const down = apply(converted(7), layoutOps(converted(7)));
    const at = (doc: CanvasDocument, id: string) => boxOf(doc.elements.find((el) => el.id === id) as CanvasElement);
    expect(at(down, 'n1').y).toBeGreaterThan(at(down, 'n0').y);
    const right = apply(converted(7, { direction: 'right' }), layoutOps(converted(7, { direction: 'right' })));
    expect(at(right, 'n1').x).toBeGreaterThan(at(right, 'n0').x);
  });

  it('gives a group the box around its members', () => {
    const doc = converted(12, { group: 4 });
    const after = apply(doc, layoutOps(doc));
    const group = boxOf(after.elements.find((el) => el.id === 'g_core') as CanvasElement);
    for (const id of ['n0', 'n1', 'n2', 'n3']) {
      const member = boxOf(after.elements.find((el) => el.id === id) as CanvasElement);
      expect(member.x).toBeGreaterThanOrEqual(group.x);
      expect(member.y).toBeGreaterThanOrEqual(group.y);
      expect(member.x + member.w).toBeLessThanOrEqual(group.x + group.w);
      expect(member.y + member.h).toBeLessThanOrEqual(group.y + group.h);
    }
  });

  it('touches nothing unmarked and keeps other data', () => {
    const doc = converted(3);
    doc.elements.push({ id: 'own_note', kind: 'note', label: 'Mine', x: 900, y: 900, w: 180, h: 120 });
    (doc.elements[0] as CanvasElement).data = { [LAYOUT_MARK]: 'down', source: 'diagram' };
    const ops = layoutOps(doc);
    expect(ops.map((op) => (op as { id: string }).id).sort()).toEqual(['n0', 'n1', 'n2']);
    const after = apply(doc, ops);
    expect(after.elements.find((el) => el.id === 'own_note')).toEqual(doc.elements.find((el) => el.id === 'own_note'));
    expect(after.elements.find((el) => el.id === 'n0')?.data).toEqual({ source: 'diagram' });
  });
});

describe('the page lays a converted diagram out once', () => {
  let current: Controller | null = null;
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => {
    act(() => current?.dispose());
    current = null;
    vi.useRealTimers();
  });

  function open() {
    const made = makeController();
    current = made.controller;
    render(<App controller={made.controller} />);
    return made;
  }

  it('in edit mode: sends the positions as an ordinary edit', () => {
    const { controller, transport } = open();
    transport.deliver(initBody({ document: converted(60), mode: 'edit' }));
    expect(hasPendingLayout(controller.store.getState().document)).toBe(false);
    act(() => void vi.advanceTimersByTime(400));
    const batches = transport.ofType('ops');
    expect(batches).toHaveLength(1);
    expect((batches[0]?.ops as DocOp[]).every((op) => op.op === 'update')).toBe(true);
    expect(batches[0]?.ops).toHaveLength(60);
  });

  it('in read mode: waits, and lays out when the page may edit', () => {
    const { controller, transport } = open();
    transport.deliver(initBody({ document: converted(10), mode: 'read' }));
    act(() => void vi.advanceTimersByTime(400));
    expect(transport.ofType('ops')).toHaveLength(0);
    expect(hasPendingLayout(controller.store.getState().document)).toBe(true);
    transport.deliver({ type: 'set_mode', mode: 'edit' });
    act(() => void vi.advanceTimersByTime(400));
    expect(transport.ofType('ops')).toHaveLength(1);
    expect(hasPendingLayout(controller.store.getState().document)).toBe(false);
  });

  it('does not lay out again a document that was laid out (the owner moved things)', () => {
    const { transport } = open();
    const doc = converted(10);
    const laidOut = apply(doc, layoutOps(doc));
    transport.deliver(initBody({ document: laidOut, mode: 'edit' }));
    act(() => void vi.advanceTimersByTime(400));
    expect(transport.ofType('ops')).toHaveLength(0);
  });
});
