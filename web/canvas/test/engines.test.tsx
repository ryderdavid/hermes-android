import { act, fireEvent, within } from '@testing-library/react';
import { afterEach, describe, expect, it } from 'vitest';
import { createEngine } from '../src/engine';
import { ListEngine } from '../src/engine/list/ListEngine';
import { ReactFlowEngine } from '../src/engine/reactflow/ReactFlowEngine';
import type { CanvasEngine } from '../src/engine/types';
import { applyOps } from '../src/model/ops';
import type { CanvasDocument } from '../src/model/types';
import { factsUpdate, sampleDocument, sampleFacts } from './fixtures';
import { mountEngine, sampleInput } from './helpers';

const HOSTILE = '<img src=x onerror="window.__pwned=1"><script>window.__pwned=1</script>';

let cleanup: (() => void) | null = null;
afterEach(() => {
  cleanup?.();
  cleanup = null;
  delete (window as unknown as { __pwned?: number }).__pwned;
});

function mount(engine: CanvasEngine, input = sampleInput()) {
  const mounted = mountEngine(engine, input);
  cleanup = mounted.unmount;
  return mounted;
}

const nodeEl = (container: HTMLElement, id: string): HTMLElement => {
  const el = container.querySelector<HTMLElement>(`[data-element-id="${id}"]`);
  if (!el) throw new Error(`element ${id} is not drawn`);
  return el;
};

describe('engine choice', () => {
  it('is React Flow by default and the list engine on ?engine=list', () => {
    expect(createEngine('?channel=x')).toBeInstanceOf(ReactFlowEngine);
    expect(createEngine('?engine=reactflow')).toBeInstanceOf(ReactFlowEngine);
    expect(createEngine('?channel=x&engine=list')).toBeInstanceOf(ListEngine);
  });

  it('reports a name and a version for ready', () => {
    const rf = new ReactFlowEngine();
    expect(rf.name).toBe('reactflow');
    expect(rf.version).toMatch(/^12\.\d+\.\d+$/);
    expect(new ListEngine().name).toBe('list');
  });
});

describe('ReactFlowEngine', () => {
  it('draws every kind from the shared fixture, and a placeholder for the unknown kind', () => {
    const { container } = mount(new ReactFlowEngine());
    expect(container.querySelectorAll('.react-flow__node')).toHaveLength(12);
    expect(nodeEl(container, 'n_start').className).toContain('hc-shape-pill');
    expect(nodeEl(container, 'n_start').className).toContain('hc-tone-info');
    expect(nodeEl(container, 'n_check').className).toContain('hc-shape-diamond');
    expect(nodeEl(container, 'n_ship').className).toContain('hc-shape-box');
    expect(nodeEl(container, 'n_fix').className).toContain('hc-tone-bad');
    expect(nodeEl(container, 't_reminder').className).toContain('hc-note');
    expect(nodeEl(container, 't_pin').className).toContain('is-attached');
    expect(nodeEl(container, 'g_plan').className).toContain('hc-group');
    const placeholder = nodeEl(container, 's_scribble');
    expect(placeholder.className).toContain('hc-placeholder');
    expect(placeholder.textContent).toContain('unknown: stroke');
    expect(placeholder.textContent).toContain('Hand-drawn arrow');
    const img = nodeEl(container, 'i_shot').querySelector('img');
    expect(img?.getAttribute('src')).toMatch(/^data:image\/png;base64,/);
    expect(img?.getAttribute('alt')).toBe('The settings screen');
  });

  it('keeps the React Flow attribution', () => {
    const { container } = mount(new ReactFlowEngine());
    expect(container.querySelector('.react-flow__attribution')?.textContent).toContain('React Flow');
  });

  it('draws a live card from facts: title, status, detail, progress and time', () => {
    const { container } = mount(new ReactFlowEngine());
    const card = nodeEl(container, 'c_thread');
    expect(card.textContent).toContain('Fix the model picker');
    expect(card.textContent).toContain('running');
    expect(card.textContent).toContain('Running the test suite');
    expect(card.textContent).toMatch(/as of \d\d:\d\d, \d+ Nov/);
    expect(card.querySelector('progress')?.getAttribute('value')).toBe('0.6');
    expect(card.className).not.toContain('is-stale');
    expect(within(card).queryByTestId('stale-chip')).toBeNull();
  });

  it('draws a card as STALE when facts say stale, with the last good reading', () => {
    const { container } = mount(new ReactFlowEngine());
    const card = nodeEl(container, 'c_lost');
    expect(card.className).toContain('is-stale');
    expect(within(card).getByTestId('stale-chip').textContent).toBe('Stale');
    expect(card.textContent).toContain('last: done');
    expect(card.textContent).toMatch(/as of \d\d:\d\d, 27 Nov/);
  });

  it('draws a card with no facts as STALE and never as healthy', () => {
    const { container } = mount(new ReactFlowEngine());
    const card = nodeEl(container, 'c_bead');
    expect(card.className).toContain('is-stale');
    expect(within(card).getByTestId('stale-chip')).toBeTruthy();
    expect(card.textContent).toContain('no reading');
    expect(card.textContent).toContain('never read');
    expect(card.textContent).toContain('Canvas page');
  });

  it('redraws cards when facts change', () => {
    const engine = new ReactFlowEngine();
    const { container } = mount(engine);
    act(() => engine.setFacts({ ...sampleFacts(), ...factsUpdate() }));
    expect(nodeEl(container, 'c_thread').textContent).toContain('All tests passed');
    expect(nodeEl(container, 'c_thread').textContent).toContain('done');
    expect(nodeEl(container, 'c_bead').className).not.toContain('is-stale');
    expect(nodeEl(container, 'c_lost').className).toContain('is-stale');
  });

  it('sends open_ref from Open, and ask_about and start_thread from the menu', () => {
    const { container, host } = mount(new ReactFlowEngine());
    const card = nodeEl(container, 'c_thread');
    fireEvent.click(within(card).getByRole('button', { name: 'Open Fix the model picker' }));
    fireEvent.click(within(card).getByRole('button', { name: 'More actions for Fix the model picker' }));
    fireEvent.click(within(container).getByRole('menuitem', { name: 'Ask about this' }));
    fireEvent.click(within(card).getByRole('button', { name: 'More actions for Fix the model picker' }));
    fireEvent.click(within(container).getByRole('menuitem', { name: 'Start a thread from this' }));
    expect(host.actions).toEqual([
      ['open_ref', 'c_thread'],
      ['ask_about', 'c_thread'],
      ['start_thread', 'c_thread'],
    ]);
    expect(host.edits).toEqual([]);
  });

  it('renders hostile markup in labels as text only', () => {
    const doc = sampleDocument();
    for (const el of doc.elements) el.label = HOSTILE;
    const facts = { c_thread: { title: HOSTILE, detail: HOSTILE, status: HOSTILE, read_at: HOSTILE, stale: false } };
    const { container } = mount(new ReactFlowEngine(), sampleInput({ document: doc, facts }));
    expect(container.querySelectorAll('script')).toHaveLength(0);
    expect(container.querySelectorAll('img[src="x"]')).toHaveLength(0);
    expect(container.querySelectorAll('[onerror]')).toHaveLength(0);
    expect(container.querySelectorAll('img')).toHaveLength(1);
    expect(nodeEl(container, 'n_start').textContent).toContain(HOSTILE);
    expect(nodeEl(container, 'c_thread').textContent).toContain(HOSTILE);
    expect(nodeEl(container, 's_scribble').textContent).toContain(HOSTILE);
    expect((window as unknown as { __pwned?: number }).__pwned).toBeUndefined();
  });

  it('applies a new document after remote operations', () => {
    const engine = new ReactFlowEngine();
    const { container } = mount(engine);
    const ops = [{ op: 'create' as const, element: { id: 'n_agent', kind: 'node', label: 'From the agent', x: 0, y: 0, w: 100, h: 50 } }];
    const result = applyOps(sampleDocument(), ops);
    if (!result.ok) throw new Error('fixture');
    act(() => engine.setDocument(result.document, { cause: 'remote', ops }));
    expect(nodeEl(container, 'n_agent').textContent).toContain('From the agent');
    expect(container.querySelectorAll('.react-flow__node')).toHaveLength(13);
  });

  it('reports a tap as selection, and adds to it when select-more is on', () => {
    const engine = new ReactFlowEngine();
    const { container, host } = mount(engine);
    fireEvent.click(nodeEl(container, 'n_start'));
    expect(host.selections.at(-1)).toEqual(['n_start']);
    act(() => engine.setSelection(['n_start']));
    expect(nodeEl(container, 'n_start').className).toContain('is-selected');
    act(() => engine.setSelectMore(true));
    fireEvent.click(nodeEl(container, 'n_ship'));
    expect(host.selections.at(-1)).toEqual(['n_start', 'n_ship']);
  });

  it('shows resize and connect controls only in edit mode', () => {
    const engine = new ReactFlowEngine();
    const { container } = mount(engine, sampleInput({ selection: ['n_start'] }));
    expect(nodeEl(container, 'n_start').querySelector('.hc-resize')).not.toBeNull();
    expect(container.querySelector('.hc-flow')?.className).not.toContain('is-read');
    act(() => engine.setMode('read'));
    expect(nodeEl(container, 'n_start').querySelector('.hc-resize')).toBeNull();
    expect(container.querySelector('.hc-flow')?.className).toContain('is-read');
    expect(container.querySelector('.react-flow__node.draggable')).toBeNull();
  });
});

describe('ListEngine', () => {
  it('draws the same fixture through the same interface', () => {
    const { container } = mount(new ListEngine());
    const elements = container.querySelectorAll('ul[aria-label="Elements"] > li');
    const connections = container.querySelectorAll('ul[aria-label="Connections"] > li');
    expect([...elements].map((li) => li.getAttribute('data-element-id'))).toEqual([
      'g_plan', 'n_start', 'n_check', 'n_ship', 'n_fix', 't_reminder', 'i_shot', 't_pin', 'c_thread', 'c_bead', 'c_lost', 's_scribble',
    ]);
    expect(connections).toHaveLength(4);
    expect(connections[1]?.textContent).toContain('Tests pass? to Ship');
    expect(connections[1]?.textContent).toContain('yes');
    expect(connections[3]?.textContent).toContain('to and from');
    expect(nodeEl(container, 's_scribble').textContent).toContain('unknown: stroke');
    expect(nodeEl(container, 'c_thread').textContent).toContain('running');
    expect(nodeEl(container, 'c_bead').textContent).toContain('Stale');
    expect(nodeEl(container, 'c_lost').textContent).toContain('Stale, last done');
    expect(nodeEl(container, 't_pin').textContent).toContain('in Screenshot');
  });

  it('is read-only, reports selection and card actions', () => {
    const engine = new ListEngine();
    const { container, host } = mount(engine);
    expect(engine.editable).toBe(false);
    fireEvent.click(within(nodeEl(container, 'n_ship')).getByRole('button'));
    expect(host.selections.at(-1)).toEqual(['n_ship']);
    fireEvent.click(within(container).getByRole('button', { name: 'Ask about Fix the model picker' }));
    expect(host.actions).toEqual([['ask_about', 'c_thread']]);
    expect(host.edits).toEqual([]);
  });

  it('renders hostile markup as text only', () => {
    const doc = sampleDocument();
    for (const el of doc.elements) el.label = HOSTILE;
    const { container } = mount(new ListEngine(), sampleInput({ document: doc }));
    expect(container.querySelectorAll('script, img')).toHaveLength(0);
    expect(nodeEl(container, 'n_start').textContent).toContain(HOSTILE);
  });

  it('follows document changes', () => {
    const engine = new ListEngine();
    const { container } = mount(engine);
    const result = applyOps(sampleDocument(), [{ op: 'delete', id: 'n_check' }]);
    if (!result.ok) throw new Error('fixture');
    const doc: CanvasDocument = result.document;
    act(() => engine.setDocument(doc, { cause: 'remote', ops: [] }));
    expect(container.querySelectorAll('ul[aria-label="Elements"] > li')).toHaveLength(11);
    expect(container.querySelectorAll('ul[aria-label="Connections"] > li')).toHaveLength(1);
  });
});
