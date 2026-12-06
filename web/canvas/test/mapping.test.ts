import { describe, expect, it } from 'vitest';
import {
  type FlowNode,
  PLACEHOLDER_TYPE,
  containerAt,
  descendantsOf,
  fromFlowViewport,
  geometryOps,
  toFlow,
  toFlowViewport,
} from '../src/engine/reactflow/mapping';
import { boxOf } from '../src/model/geometry';
import { applyOps } from '../src/model/ops';
import type { CanvasDocument, DocOp } from '../src/model/types';
import { sampleDocument, sampleFacts, sampleImages } from './fixtures';

function flowOf(doc: CanvasDocument, previous: FlowNode[] = []) {
  return toFlow({ document: doc, facts: sampleFacts(), images: sampleImages(), mode: 'edit', selection: ['n_ship'] }, previous);
}

function apply(doc: CanvasDocument, ops: DocOp[]): CanvasDocument {
  const result = applyOps(doc, ops);
  if (!result.ok) throw new Error(result.error.message);
  return result.document;
}

const move = (nodes: FlowNode[], id: string, dx: number, dy: number): FlowNode[] =>
  nodes.map((n) => (n.id === id ? { ...n, position: { x: n.position.x + dx, y: n.position.y + dy } } : n));

describe('document to engine', () => {
  it('draws every non-edge element as a node and every drawable edge as an edge', () => {
    const { nodes, edges } = flowOf(sampleDocument());
    expect(nodes.map((n) => n.id)).toEqual([
      'g_plan', 'n_start', 'n_check', 'n_ship', 'n_fix', 't_reminder', 'i_shot', 't_pin', 'c_thread', 'c_bead', 'c_lost', 's_scribble',
    ]);
    expect(edges.map((e) => [e.id, e.source, e.target])).toEqual([
      ['e_start_check', 'n_start', 'n_check'],
      ['e_check_ship', 'n_check', 'n_ship'],
      ['e_check_fix', 'n_check', 'n_fix'],
      ['e_note_ship', 't_reminder', 'n_ship'],
    ]);
  });

  it('uses absolute coordinates and never React Flow parenting', () => {
    const { nodes } = flowOf(sampleDocument());
    const start = nodes.find((n) => n.id === 'n_start');
    expect(start?.position).toEqual({ x: 32, y: 64 });
    expect(start?.width).toBe(140);
    expect(nodes.every((n) => n.parentId === undefined)).toBe(true);
  });

  it('draws an unknown kind as a placeholder', () => {
    const { nodes } = flowOf(sampleDocument());
    expect(nodes.find((n) => n.id === 's_scribble')?.type).toBe(PLACEHOLDER_TYPE);
  });

  it('shows direction with an arrow unless directed is false', () => {
    const { edges } = flowOf(sampleDocument());
    expect(edges.find((e) => e.id === 'e_check_ship')?.markerEnd).toBeDefined();
    expect(edges.find((e) => e.id === 'e_note_ship')?.markerEnd).toBeUndefined();
    expect(edges.find((e) => e.id === 'e_check_ship')?.label).toBe('yes');
  });

  it('hands cards their facts and images their data URL', () => {
    const { nodes } = flowOf(sampleDocument());
    expect(nodes.find((n) => n.id === 'c_thread')?.data.fact?.status).toBe('running');
    expect(nodes.find((n) => n.id === 'c_bead')?.data.fact).toBeUndefined();
    expect(nodes.find((n) => n.id === 'i_shot')?.data.imageUrl).toBe(sampleImages().img_shot_1);
    expect(nodes.find((n) => n.id === 'n_ship')?.selected).toBe(true);
  });

  it('reuses unchanged nodes so the engine keeps its measurements', () => {
    const doc = sampleDocument();
    const first = flowOf(doc).nodes;
    const again = flowOf(apply(doc, [{ op: 'update', id: 'n_start', patch: { x: 40 } }]), first).nodes;
    expect(again.find((n) => n.id === 'n_ship')).toBe(first.find((n) => n.id === 'n_ship'));
    expect(again.find((n) => n.id === 'n_start')).not.toBe(first.find((n) => n.id === 'n_start'));
  });

  it('keeps an edge with a missing end in the document, undrawn', () => {
    const doc = sampleDocument();
    doc.elements.push({ id: 'e_dangling', kind: 'edge', label: '', source: 'n_start', target: 'ghost' });
    expect(flowOf(doc).edges.find((e) => e.id === 'e_dangling')).toBeUndefined();
  });

  it('draws an element with no geometry at a default box without writing it back', () => {
    const doc: CanvasDocument = { schema: 1, elements: [{ id: 'q_bare', kind: 'hologram', label: 'Bare' }] };
    const { nodes } = flowOf(doc);
    expect(nodes[0]?.position).toEqual({ x: 0, y: 0 });
    expect(geometryOps(doc, nodes)).toEqual([]);
    expect(doc.elements[0]).toEqual({ id: 'q_bare', kind: 'hologram', label: 'Bare' });
  });
});

describe('engine to operations', () => {
  it('emits nothing when nothing moved, even for fractional coordinates', () => {
    const doc = sampleDocument();
    (doc.elements[1] as { x: number }).x = 32.123456;
    expect(geometryOps(doc, flowOf(doc).nodes)).toEqual([]);
  });

  it('emits one update with only what changed', () => {
    const doc = sampleDocument();
    const nodes = move(flowOf(doc).nodes, 't_reminder', 12.34, 0);
    expect(geometryOps(doc, nodes)).toEqual([{ op: 'update', id: 't_reminder', patch: { x: 612.3 } }]);
  });

  it('emits a resize as w and h', () => {
    const doc = sampleDocument();
    const nodes = flowOf(doc).nodes.map((n) => (n.id === 'n_fix' ? { ...n, width: 200, height: 80 } : n));
    expect(geometryOps(doc, nodes)).toEqual([{ op: 'update', id: 'n_fix', patch: { w: 200, h: 80 } }]);
  });

  it('sets parent when a dragged element lands in a group and clears it when it leaves', () => {
    const doc = sampleDocument();
    const into = move(flowOf(doc).nodes, 't_reminder', -500, 100);
    expect(geometryOps(doc, into, ['t_reminder'])).toEqual([
      { op: 'update', id: 't_reminder', patch: { x: 100, y: 120, parent: 'g_plan' } },
    ]);
    const out = move(flowOf(doc).nodes, 'n_fix', 0, 400);
    expect(geometryOps(doc, out, ['n_fix'])).toEqual([{ op: 'update', id: 'n_fix', patch: { y: 600, parent: null } }]);
  });

  it('attaches a note dropped on an image to that image', () => {
    const doc = sampleDocument();
    const el = doc.elements.find((e) => e.id === 't_reminder');
    if (!el) throw new Error('fixture');
    expect(containerAt(doc, el, { x: 700, y: 250 }, boxOf)).toBe('i_shot');
    const node = doc.elements.find((e) => e.id === 'n_ship');
    if (!node) throw new Error('fixture');
    expect(containerAt(doc, node, { x: 700, y: 250 }, boxOf)).toBeNull();
  });

  it('does not re-parent elements that only followed their group', () => {
    const doc = sampleDocument();
    const nodes = flowOf(doc).nodes.map((n) =>
      ['g_plan', ...descendantsOf(doc, 'g_plan')].includes(n.id)
        ? { ...n, position: { x: n.position.x + 1000, y: n.position.y } }
        : n,
    );
    const ops = geometryOps(doc, nodes, ['g_plan']);
    expect(ops).toHaveLength(5);
    expect(ops.every((op) => op.op === 'update' && Object.keys(op.patch).join() === 'x')).toBe(true);
  });

  it('finds descendants through nested parents', () => {
    const doc = sampleDocument();
    expect(descendantsOf(doc, 'g_plan').sort()).toEqual(['n_check', 'n_fix', 'n_ship', 'n_start']);
    expect(descendantsOf(doc, 'i_shot')).toEqual(['t_pin']);
  });

  it('converts the viewport both ways', () => {
    expect(toFlowViewport({ x: 100, y: 50, zoom: 2 })).toEqual({ x: -200, y: -100, zoom: 2 });
    expect(fromFlowViewport({ x: -200, y: -100, zoom: 2 })).toEqual({ x: 100, y: 50, zoom: 2 });
  });
});

describe('round trip: document, engine, edits, document', () => {
  it('preserves ids, unknown kinds, unknown fields, data and foreign engine_data', () => {
    const original = sampleDocument();
    const pristine = JSON.stringify(original);

    // The engine draws it, the owner moves and resizes things, the edits come back as operations.
    let nodes = flowOf(original).nodes;
    nodes = move(nodes, 'n_ship', 10, 20);
    nodes = move(nodes, 's_scribble', -30, 5);
    nodes = nodes.map((n) => (n.id === 'c_thread' ? { ...n, width: 300 } : n));
    const ops = geometryOps(original, nodes);
    const edited = apply(original, [...ops, { op: 'update', id: 'e_check_fix', patch: { label: 'not yet' } }]);

    expect(JSON.stringify(original)).toBe(pristine);
    expect(edited.elements.map((el) => el.id)).toEqual(original.elements.map((el) => el.id));
    expect(edited.engine_data).toEqual(JSON.parse(pristine).engine_data);
    expect(JSON.stringify(edited.engine_data)).toBe(JSON.stringify(original.engine_data));

    const get = (doc: CanvasDocument, id: string) => doc.elements.find((el) => el.id === id);
    // Unknown kind: moved, every other field byte for byte.
    expect(get(edited, 's_scribble')).toEqual({ ...get(original, 's_scribble'), x: 850, y: 25 });
    expect(Object.keys(get(edited, 's_scribble') ?? {})).toEqual(Object.keys(get(original, 's_scribble') ?? {}));
    // data and unknown fields.
    expect(get(edited, 'n_ship')?.data).toEqual({ owner: 'ryder', weight: 3 });
    expect(get(edited, 'n_fix')?.x_reviewed_by).toBe('someone');
    expect(get(edited, 'e_check_fix')).toEqual({ ...get(original, 'e_check_fix'), label: 'not yet' });
    // Untouched elements are byte-for-byte the same.
    for (const el of original.elements) {
      if (['n_ship', 's_scribble', 'c_thread', 'e_check_fix'].includes(el.id)) continue;
      expect(JSON.stringify(get(edited, el.id))).toBe(JSON.stringify(el));
    }
  });

  it('a document that is only drawn serialises exactly as it arrived', () => {
    const text = JSON.stringify(sampleDocument());
    const doc = JSON.parse(text) as CanvasDocument;
    const { nodes } = flowOf(doc);
    const after = apply(doc, geometryOps(doc, nodes));
    expect(JSON.stringify(after)).toBe(text);
  });

  it('puts nothing of React Flow into the document', () => {
    const doc = sampleDocument();
    let nodes: FlowNode[] = flowOf(doc).nodes.map((n) => ({ ...n, measured: { width: 1, height: 1 }, dragging: true }));
    nodes = move(nodes, 'n_start', 5, 5);
    const edited = apply(doc, geometryOps(doc, nodes, ['n_start']));
    const text = JSON.stringify({ ...edited, engine_data: undefined });
    for (const word of ['position', 'measured', 'dragging', 'selected', 'zIndex', 'hermes_', 'sourceHandle', 'markerEnd', 'parentId']) {
      expect(text).not.toContain(word);
    }
    const allowed = new Set(Object.keys(Object.assign({}, ...doc.elements)));
    for (const el of edited.elements) for (const key of Object.keys(el)) expect(allowed.has(key)).toBe(true);
  });
});
