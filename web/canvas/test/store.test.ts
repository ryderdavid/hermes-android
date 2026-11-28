import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import { decodeInbound } from '../src/bridge/bridge';
import type { InboundMessage, OutboundMessage } from '../src/bridge/messages';
import { LIMITS } from '../src/model/limits';
import type { CanvasElement, DocOp } from '../src/model/types';
import { CanvasStore, type StoreEvent } from '../src/sync/store';
import { CHANNEL, envelope, factsUpdate, initBody, sampleDocument } from './fixtures';

function inbound(body: Record<string, unknown>): InboundMessage {
  const decoded = decodeInbound(envelope(body), CHANNEL);
  if (!decoded.ok) throw new Error(`fixture message refused: ${decoded.detail}`);
  return decoded.message;
}

function setup(mode: 'edit' | 'read' = 'edit') {
  const sent: OutboundMessage[] = [];
  const events: StoreEvent[] = [];
  const store = new CanvasStore({ send: (m) => (sent.push(m), true), debounceMs: 300 });
  store.subscribe((e) => events.push(e));
  store.handle(inbound(initBody({ mode })));
  const ops = () => sent.filter((m): m is Extract<OutboundMessage, { type: 'ops' }> => m.type === 'ops');
  return { store, sent, events, ops };
}

const move = (id: string, x: number): DocOp => ({ op: 'update', id, patch: { x } });
const find = (store: CanvasStore, id: string): CanvasElement | undefined =>
  store.getState().document.elements.find((el) => el.id === id);

describe('optimistic sync', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('applies an edit at once and sends it after the quiet period', () => {
    const { store, ops } = setup();
    expect(store.edit([move('n_start', 50)])).toBe(true);
    expect(find(store, 'n_start')?.x).toBe(50);
    expect(ops()).toHaveLength(0);
    vi.advanceTimersByTime(299);
    expect(ops()).toHaveLength(0);
    vi.advanceTimersByTime(1);
    expect(ops()).toEqual([{ type: 'ops', ops: [move('n_start', 50)], local_seq: 1, base_revision: 4 }]);
  });

  it('batches edits made close together and merges repeated updates of one element', () => {
    const { store, ops } = setup();
    store.edit([move('n_start', 50)]);
    vi.advanceTimersByTime(200);
    store.edit([move('n_start', 60)]);
    store.edit([{ op: 'update', id: 'n_start', patch: { y: 7 } }]);
    store.edit([move('n_ship', 5)]);
    vi.advanceTimersByTime(200);
    expect(ops()).toHaveLength(0);
    vi.advanceTimersByTime(100);
    expect(ops()).toHaveLength(1);
    expect(ops()[0]?.ops).toEqual([{ op: 'update', id: 'n_start', patch: { x: 60, y: 7 } }, move('n_ship', 5)]);
  });

  it('ack advances the revision and local_seq rises by one per batch', () => {
    const { store, ops } = setup();
    store.edit([move('n_start', 50)]);
    vi.advanceTimersByTime(300);
    store.handle(inbound({ type: 'ack', local_seq: 1, revision: 5 }));
    expect(store.getState().revision).toBe(5);
    expect(store.getState().unsaved).toBe(0);
    store.edit([move('n_start', 70)]);
    vi.advanceTimersByTime(300);
    expect(ops()[1]).toMatchObject({ local_seq: 2, base_revision: 5 });
  });

  it('holds later edits until the batch in flight is acknowledged', () => {
    const { store, ops } = setup();
    store.edit([move('n_start', 50)]);
    vi.advanceTimersByTime(300);
    store.edit([move('n_ship', 5)]);
    vi.advanceTimersByTime(1000);
    expect(ops()).toHaveLength(1);
    expect(store.getState().unsaved).toBe(2);
    store.handle(inbound({ type: 'ack', local_seq: 1, revision: 5 }));
    expect(ops()).toHaveLength(2);
    expect(ops()[1]).toMatchObject({ ops: [move('n_ship', 5)], local_seq: 2, base_revision: 5 });
  });

  it('ignores an ack for a batch that is not in flight', () => {
    const { store } = setup();
    store.edit([move('n_start', 50)]);
    vi.advanceTimersByTime(300);
    store.handle(inbound({ type: 'ack', local_seq: 9, revision: 99 }));
    expect(store.getState().revision).toBe(4);
    expect(store.getState().unsaved).toBe(1);
  });

  it('reject replaces the document, keeps surviving selection, drops queued edits and shows a notice', () => {
    const { store, ops, events } = setup();
    store.edit([{ op: 'create', element: { id: 'n_mine', kind: 'node', label: 'Mine', x: 0, y: 0, w: 10, h: 10 } }]);
    store.select(['n_mine', 'n_start']);
    vi.advanceTimersByTime(300);
    store.edit([move('n_start', 77)]);
    const server = sampleDocument();
    server.elements = server.elements.filter((el) => el.id !== 'n_fix');
    store.handle(inbound({ type: 'reject', local_seq: 1, reason: 'stale_revision', document: server, revision: 9 }));
    const state = store.getState();
    expect(state.document).toEqual(server);
    expect(state.revision).toBe(9);
    expect(state.selection).toEqual(['n_start']);
    expect(state.unsaved).toBe(0);
    expect(state.notice?.text).toMatch(/not saved/);
    expect(events.some((e) => e.type === 'document' && e.cause === 'reject')).toBe(true);
    vi.advanceTimersByTime(2000);
    expect(ops()).toHaveLength(1);
  });

  it('applies remote operations without echoing them back', () => {
    const { store, sent, ops } = setup();
    const before = sent.length;
    store.handle(
      inbound({
        type: 'apply',
        revision: 5,
        ops: [
          { op: 'create', element: { id: 'n_agent', kind: 'node', label: 'Agent', x: 1, y: 2, w: 3, h: 4 } },
          { op: 'connect', id: 'e_agent', source: 'n_start', target: 'n_agent' },
        ],
      }),
    );
    expect(find(store, 'n_agent')).toBeDefined();
    expect(find(store, 'e_agent')?.kind).toBe('edge');
    expect(store.getState().revision).toBe(5);
    vi.advanceTimersByTime(5000);
    expect(ops()).toHaveLength(0);
    expect(sent.slice(before).filter((m) => m.type !== 'selection')).toEqual([]);
    expect(store.getState().unsaved).toBe(0);
  });

  it('a later local batch is based on the revision a remote apply brought', () => {
    const { store, ops } = setup();
    store.handle(inbound({ type: 'apply', revision: 8, ops: [{ op: 'delete', id: 'e_note_ship' }] }));
    store.edit([move('n_start', 50)]);
    vi.advanceTimersByTime(300);
    expect(ops()[0]).toMatchObject({ base_revision: 8, local_seq: 1 });
  });

  it('reports remote operations it could not apply', () => {
    const { store, sent } = setup();
    store.handle(inbound({ type: 'apply', revision: 5, ops: [{ op: 'delete', id: 'n_not_here' }] }));
    expect(sent.some((m) => m.type === 'error')).toBe(true);
    expect(store.getState().revision).toBe(5);
  });

  it('treats hints inside apply as hints, not as document changes', () => {
    const { store, events } = setup();
    store.handle(
      inbound({ type: 'apply', revision: 5, ops: [{ op: 'select', ids: ['n_ship'] }, { op: 'set_viewport', x: 1, y: 2, zoom: 2 }] }),
    );
    expect(store.getState().selection).toEqual(['n_ship']);
    expect(events).toContainEqual({ type: 'viewport_hint', viewport: { x: 1, y: 2, zoom: 2 } });
    expect(store.getState().document).toEqual(sampleDocument());
  });
});

describe('limits and modes', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('refuses a local edit over a limit with a notice and sends nothing', () => {
    const { store, ops } = setup();
    const before = store.getState().document;
    const many: DocOp[] = Array.from({ length: LIMITS.elements }, (_, i) => ({
      op: 'create',
      element: { id: `n_x${i}`, kind: 'node', label: '', x: 0, y: 0, w: 1, h: 1 },
    }));
    expect(store.edit(many.slice(0, 200))).toBe(true);
    expect(store.edit(many.slice(200, 400))).toBe(true);
    expect(store.edit(many.slice(400, 500))).toBe(false);
    expect(store.getState().notice?.text).toMatch(/at most 500/);
    expect(store.getState().document.elements).toHaveLength(before.elements.length + 400);
    expect(store.edit([{ op: 'update', id: 'n_start', patch: { label: 'x'.repeat(501) } }])).toBe(false);
    vi.advanceTimersByTime(300);
    expect(ops()).toHaveLength(1);
    expect(ops()[0]?.ops).toHaveLength(200);
  });

  it('never puts more than 200 operations in one batch', () => {
    const { store, ops } = setup();
    for (let i = 0; i < 250; i++) {
      store.edit([{ op: 'create', element: { id: `n_y${i}`, kind: 'node', label: '', x: 0, y: 0, w: 1, h: 1 } }]);
    }
    vi.advanceTimersByTime(300);
    expect(ops()[0]?.ops).toHaveLength(200);
    store.handle(inbound({ type: 'ack', local_seq: 1, revision: 5 }));
    expect(ops()[1]?.ops).toHaveLength(50);
    expect(ops()[1]?.local_seq).toBe(2);
  });

  it('changes nothing in read mode', () => {
    const { store, ops } = setup('read');
    expect(store.edit([move('n_start', 50)])).toBe(false);
    expect(find(store, 'n_start')?.x).toBe(32);
    vi.advanceTimersByTime(1000);
    expect(ops()).toHaveLength(0);
    store.handle(inbound({ type: 'set_mode', mode: 'edit' }));
    expect(store.edit([move('n_start', 50)])).toBe(true);
  });

  it('ignores everything but init and theme before init', () => {
    const sent: OutboundMessage[] = [];
    const store = new CanvasStore({ send: (m) => (sent.push(m), true) });
    store.handle(inbound({ type: 'set_mode', mode: 'edit' }));
    store.handle(inbound({ type: 'apply', revision: 3, ops: [] }));
    expect(store.getState().initialized).toBe(false);
    expect(store.getState().mode).toBe('read');
    expect(store.edit([move('n_start', 1)])).toBe(false);
  });
});

describe('facts, selection, images, actions', () => {
  beforeEach(() => vi.useFakeTimers());
  afterEach(() => vi.useRealTimers());

  it('merges a partial facts update and leaves the document and revision alone', () => {
    const { store } = setup();
    const doc = store.getState().document;
    store.handle(inbound({ type: 'facts', facts: factsUpdate() }));
    const facts = store.getState().facts;
    expect(facts.c_thread?.status).toBe('done');
    expect(facts.c_bead?.status).toBe('open');
    expect(facts.c_lost?.stale).toBe(true);
    expect(store.getState().document).toBe(doc);
    expect(store.getState().revision).toBe(4);
  });

  it('sends selection with labels in the same order, once per change', () => {
    const { store, sent } = setup();
    store.select(['n_ship', 'c_thread', 'nope']);
    store.select(['n_ship', 'c_thread']);
    const selections = sent.filter((m) => m.type === 'selection');
    expect(selections).toEqual([{ type: 'selection', ids: ['n_ship', 'c_thread'], labels: ['Ship', 'Model picker'] }]);
  });

  it('a select hint selects only ids that exist', () => {
    const { store } = setup();
    store.handle(inbound({ type: 'hint', select: ['n_start', 'ghost'] }));
    expect(store.getState().selection).toEqual(['n_start']);
  });

  it('deleting a selected element drops it from the selection', () => {
    const { store, sent } = setup();
    store.select(['n_check', 'n_ship']);
    store.edit([{ op: 'delete', id: 'n_check' }]);
    expect(store.getState().selection).toEqual(['n_ship']);
    expect(sent.filter((m) => m.type === 'selection').at(-1)).toMatchObject({ ids: ['n_ship'] });
  });

  it('adds an image the app supplies', () => {
    const { store } = setup();
    store.handle(inbound({ type: 'image', image_id: 'img_new', data_url: 'data:image/webp;base64,AAAA' }));
    expect(store.getState().images.img_new).toBe('data:image/webp;base64,AAAA');
    expect(store.getState().images.img_shot_1).toBeDefined();
  });

  it('sends an action for a card and nothing else changes', () => {
    const { store, sent } = setup();
    const doc = store.getState().document;
    store.action('open_ref', 'c_thread');
    store.action('ask_about', 'ghost');
    expect(sent.filter((m) => m.type === 'action')).toEqual([{ type: 'action', name: 'open_ref', element_id: 'c_thread' }]);
    expect(store.getState().document).toBe(doc);
  });

  it('debounces viewport reports', () => {
    const { store, sent } = setup();
    store.reportViewport({ x: 1, y: 1, zoom: 1 });
    store.reportViewport({ x: 2, y: 2, zoom: 1 });
    vi.advanceTimersByTime(300);
    expect(sent.filter((m) => m.type === 'viewport')).toEqual([{ type: 'viewport', x: 2, y: 2, zoom: 1 }]);
  });
});
