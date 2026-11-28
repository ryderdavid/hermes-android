import { describe, expect, it } from 'vitest';
import { LIMITS, jsonBytes } from '../src/model/limits';
import { applyOps, applyOpsLenient } from '../src/model/ops';
import type { CanvasDocument, CanvasElement, DocOp } from '../src/model/types';
import { opsSequence, sampleDocument } from './fixtures';

const byId = (doc: CanvasDocument, id: string): CanvasElement | undefined => doc.elements.find((el) => el.id === id);

function mustApply(doc: CanvasDocument, ops: DocOp[]): CanvasDocument {
  const result = applyOps(doc, ops);
  if (!result.ok) throw new Error(`refused: ${result.error.reason} ${result.error.message}`);
  return result.document;
}

describe('operations', () => {
  it('create adds the element exactly as given, unknown fields included', () => {
    const element = { id: 'n_new', kind: 'node', label: 'New', x: 1, y: 2, w: 3, h: 4, x_extra: { a: [1, 2] } };
    const doc = mustApply(sampleDocument(), [{ op: 'create', element }]);
    expect(byId(doc, 'n_new')).toEqual(element);
    expect(doc.elements).toHaveLength(17);
  });

  it('create accepts an unknown kind', () => {
    const doc = mustApply(sampleDocument(), [
      { op: 'create', element: { id: 'z_new', kind: 'hologram', label: '', x: 0, y: 0, w: 1, h: 1 } },
    ]);
    expect(byId(doc, 'z_new')?.kind).toBe('hologram');
  });

  it('update patches fields, removes a field on null, keeps everything else', () => {
    const before = sampleDocument();
    const doc = mustApply(before, [{ op: 'update', id: 'n_ship', patch: { label: 'Ship it', x: 410, tone: null } }]);
    const el = byId(doc, 'n_ship');
    expect(el?.label).toBe('Ship it');
    expect(el?.x).toBe(410);
    expect(el && 'tone' in el).toBe(false);
    expect(el?.data).toEqual({ owner: 'ryder', weight: 3 });
    expect(el?.parent).toBe('g_plan');
  });

  it('update refuses to change id or kind', () => {
    for (const patch of [{ id: 'other' }, { kind: 'note' }]) {
      const result = applyOps(sampleDocument(), [{ op: 'update', id: 'n_start', patch }]);
      expect(result.ok).toBe(false);
      if (!result.ok) expect(result.error.reason).toBe('invalid_op');
    }
  });

  it('connect is shorthand for creating an edge', () => {
    const doc = mustApply(sampleDocument(), [
      { op: 'connect', id: 'e_new', source: 'n_start', target: 'n_ship', label: 'then' },
    ]);
    expect(byId(doc, 'e_new')).toEqual({ id: 'e_new', kind: 'edge', label: 'then', source: 'n_start', target: 'n_ship' });
  });

  it('connect to a missing element is refused', () => {
    const result = applyOps(sampleDocument(), [{ op: 'connect', id: 'e_new', source: 'n_start', target: 'nope' }]);
    expect(result.ok).toBe(false);
    if (!result.ok) {
      expect(result.error.reason).toBe('unknown_element');
      expect(result.error.id).toBe('nope');
    }
  });

  it('delete cascades to every edge that touches the element', () => {
    const doc = mustApply(sampleDocument(), [{ op: 'delete', id: 'n_check' }]);
    expect(doc.elements.map((el) => el.id)).not.toEqual(expect.arrayContaining(['n_check', 'e_start_check', 'e_check_ship', 'e_check_fix']));
    expect(byId(doc, 'e_note_ship')).toBeDefined();
    expect(doc.elements).toHaveLength(12);
  });

  it('delete clears parent on the children and keeps them', () => {
    const doc = mustApply(sampleDocument(), [{ op: 'delete', id: 'g_plan' }]);
    for (const id of ['n_start', 'n_check', 'n_ship', 'n_fix']) {
      const el = byId(doc, id);
      expect(el).toBeDefined();
      expect(el && 'parent' in el).toBe(false);
    }
    const image = mustApply(sampleDocument(), [{ op: 'delete', id: 'i_shot' }]);
    expect(byId(image, 't_pin') && 'parent' in (byId(image, 't_pin') as CanvasElement)).toBe(false);
  });

  it('delete of an edge removes only the edge', () => {
    const doc = mustApply(sampleDocument(), [{ op: 'delete', id: 'e_check_ship' }]);
    expect(doc.elements).toHaveLength(15);
    expect(byId(doc, 'n_check')).toBeDefined();
  });

  it('a batch is atomic: one bad operation leaves the document unchanged', () => {
    const before = sampleDocument();
    const snapshot = JSON.stringify(before);
    const result = applyOps(before, [
      { op: 'create', element: { id: 'n_ok', kind: 'node', label: 'fine', x: 0, y: 0, w: 10, h: 10 } },
      { op: 'delete', id: 'n_missing' },
    ]);
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.error.index).toBe(1);
    expect(JSON.stringify(before)).toBe(snapshot);
  });

  it('never mutates its input and keeps untouched elements as the same objects', () => {
    const before = sampleDocument();
    const snapshot = JSON.stringify(before);
    const doc = mustApply(before, [{ op: 'update', id: 'n_start', patch: { x: 99 } }]);
    expect(JSON.stringify(before)).toBe(snapshot);
    expect(byId(doc, 's_scribble')).toBe(byId(before, 's_scribble'));
    expect(doc.engine_data).toBe(before.engine_data);
  });

  it('follows the shared ops-sequence fixture', () => {
    const sequence = opsSequence();
    let doc = sampleDocument();
    for (const batch of sequence.batches) {
      doc = mustApply(doc, batch.ops);
      expect(doc.elements).toHaveLength(batch.expect.element_count as number);
      for (const id of (batch.expect.has as string[] | undefined) ?? []) expect(byId(doc, id)).toBeDefined();
      for (const id of (batch.expect.gone as string[] | undefined) ?? []) expect(byId(doc, id)).toBeUndefined();
      for (const id of (batch.expect.parent_cleared as string[] | undefined) ?? []) {
        expect('parent' in (byId(doc, id) as CanvasElement)).toBe(false);
      }
    }
    for (const refused of sequence.refused) {
      const result = applyOps(sampleDocument(), refused.ops);
      expect(result.ok).toBe(false);
      if (!result.ok) expect(result.error.reason).toBe(refused.reason);
    }
  });

  it('lenient application skips what cannot apply and reports it', () => {
    const result = applyOpsLenient(sampleDocument(), [
      { op: 'delete', id: 'n_missing' },
      { op: 'update', id: 'n_start', patch: { label: 'Go' } },
    ]);
    expect(result.skipped).toHaveLength(1);
    expect(byId(result.document, 'n_start')?.label).toBe('Go');
  });
});

describe('limits', () => {
  const node = (i: number): CanvasElement => ({ id: `n_x${i}`, kind: 'node', label: '', x: i, y: 0, w: 10, h: 10 });

  it('refuses the element that would pass 500', () => {
    const doc: CanvasDocument = { schema: 1, elements: Array.from({ length: LIMITS.elements }, (_, i) => node(i)) };
    const result = applyOps(doc, [{ op: 'create', element: node(9999) }]);
    expect(result.ok).toBe(false);
    if (!result.ok) {
      expect(result.error.reason).toBe('limit_exceeded');
      expect(result.error.limit).toBe('elements');
    }
  });

  it('refuses a document over 262144 bytes, counted in UTF-8 bytes', () => {
    const big = (i: number): CanvasElement => ({ ...node(i), label: 'é'.repeat(500), data: { pad: 'x'.repeat(1900) } });
    let doc: CanvasDocument = { schema: 1, elements: [] };
    let i = 0;
    for (;;) {
      const next = applyOps(doc, [{ op: 'create', element: big(i) }]);
      if (!next.ok) {
        expect(next.error.reason).toBe('limit_exceeded');
        expect(next.error.limit).toBe('document_bytes');
        break;
      }
      doc = next.document;
      i += 1;
    }
    expect(jsonBytes(doc)).toBeLessThanOrEqual(LIMITS.document_bytes);
    // One more element fits in characters but not in bytes.
    expect(JSON.stringify({ ...doc, elements: [...doc.elements, big(i)] }).length).toBeLessThan(LIMITS.document_bytes);
    expect(i).toBeGreaterThan(50);
    expect(i).toBeLessThan(LIMITS.elements);
  });

  it('refuses more than 200 operations in one batch', () => {
    const ops: DocOp[] = Array.from({ length: 201 }, (_, i) => ({ op: 'create', element: node(i) }));
    const result = applyOps({ schema: 1, elements: [] }, ops);
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.error.limit).toBe('ops_per_batch');
  });

  it('refuses a label over 500 characters and data over 2048 bytes', () => {
    const long = applyOps(sampleDocument(), [{ op: 'update', id: 'n_start', patch: { label: 'x'.repeat(501) } }]);
    expect(long.ok).toBe(false);
    if (!long.ok) expect(long.error.limit).toBe('label_chars');
    const ok = applyOps(sampleDocument(), [{ op: 'update', id: 'n_start', patch: { label: 'x'.repeat(500) } }]);
    expect(ok.ok).toBe(true);
    const data = applyOps(sampleDocument(), [{ op: 'update', id: 'n_start', patch: { data: { pad: 'x'.repeat(2100) } } }]);
    expect(data.ok).toBe(false);
    if (!data.ok) expect(data.error.limit).toBe('data_bytes');
  });

  it('refuses a 21st image', () => {
    const image = (i: number): CanvasElement => ({ id: `i_x${i}`, kind: 'image', label: '', x: 0, y: 0, w: 10, h: 10, image_id: `img_${i}`, alt: '' });
    const doc: CanvasDocument = { schema: 1, elements: Array.from({ length: LIMITS.images }, (_, i) => image(i)) };
    const result = applyOps(doc, [{ op: 'create', element: image(99) }]);
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.error.limit).toBe('images');
  });
});
