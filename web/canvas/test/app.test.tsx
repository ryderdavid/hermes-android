import { act, fireEvent, render, screen } from '@testing-library/react';
import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest';
import type { Controller } from '../src/app/controller';
import { ListEngine } from '../src/engine/list/ListEngine';
import type { CanvasElement } from '../src/model/types';
import { App } from '../src/ui/App';
import { CHANNEL, darkTheme, initBody, lightTheme, sampleDocument, sampleImages } from './fixtures';
import { type FakeTransport, makeController } from './helpers';

let current: Controller | null = null;

function open(options: { search?: string; list?: boolean } = {}) {
  const made = makeController({ search: options.search, engine: options.list ? new ListEngine() : undefined });
  current = made.controller;
  render(<App controller={made.controller} />);
  return made;
}

function init(transport: FakeTransport, overrides: Record<string, unknown> = {}) {
  transport.deliver(initBody(overrides));
}

const elements = (controller: Controller): CanvasElement[] => controller.store.getState().document.elements;
const tick = (ms: number) => act(() => void vi.advanceTimersByTime(ms));
const tap = (name: string | RegExp) => fireEvent.click(screen.getByRole('button', { name }));

beforeEach(() => vi.useFakeTimers());
afterEach(() => {
  act(() => current?.dispose());
  current = null;
  vi.useRealTimers();
  document.documentElement.removeAttribute('style');
});

describe('start-up', () => {
  it('sends ready exactly once, with the engine and its version', () => {
    const { transport } = open();
    expect(transport.sent).toEqual([
      { v: 1, channel: CHANNEL, type: 'ready', engine: 'reactflow', engine_version: expect.stringMatching(/^12\./) },
    ]);
    init(transport);
    init(transport);
    expect(transport.ofType('ready')).toHaveLength(1);
  });

  it('sends nothing and says so when there is no channel', () => {
    const { transport } = open({ search: '' });
    expect(transport.sent).toEqual([]);
    expect(screen.getByText('Open this canvas from the Hermes app')).toBeTruthy();
  });

  it('drops messages for another channel or version without any change', () => {
    const { transport, controller } = open();
    transport.deliver(initBody(), 'another-document');
    transport.deliverRaw(JSON.stringify({ v: 2, channel: CHANNEL, ...initBody() }));
    transport.deliver({ type: 'run_script', code: 'alert(1)' });
    expect(controller.store.getState().initialized).toBe(false);
    expect(transport.sent).toHaveLength(1);
  });

  it('reports a malformed message for its own channel as an error', () => {
    const { transport } = open();
    transport.deliver(initBody({ mode: 'admin' }));
    expect(transport.ofType('error')[0]?.message).toMatch(/init: mode/);
  });
});

describe('modes', () => {
  it('leaves the one mode chip to the app, and shows the tools in edit mode', () => {
    const { transport } = open();
    init(transport);
    // openspec android-canvas-chat-drawer: no second, in-page mode badge.
    expect(screen.queryByTestId('mode-badge')).toBeNull();
    expect(document.querySelector('.hc-app')?.getAttribute('data-editing')).toBe('true');
    expect(screen.getByTestId('summary').textContent).toMatch(/^Canvas, editing\./);
    for (const name of ['Add node', 'Add note', 'Add group', 'Add live card', /Place an image/]) {
      expect(screen.getByRole('button', { name })).toBeTruthy();
    }
  });

  it('shows a Read only badge and no editing controls in read mode', () => {
    const { transport, controller } = open();
    init(transport, { mode: 'read' });
    expect(document.querySelector('.hc-app')?.getAttribute('data-editing')).toBe('false');
    expect(screen.queryByRole('button', { name: 'Add node' })).toBeNull();
    act(() => controller.store.select(['n_start']));
    expect(screen.queryByRole('button', { name: 'Edit' })).toBeNull();
    expect(screen.queryByRole('button', { name: 'Delete' })).toBeNull();
    expect(controller.addNode()).toBeNull();
    expect(controller.deleteSelection()).toBe(false);
    expect(controller.update('n_start', { label: 'x' })).toBe(false);
    tick(1000);
    expect(transport.ofType('ops')).toEqual([]);
    expect(elements(controller)).toEqual(sampleDocument().elements);
  });

  it('follows set_mode', () => {
    const { transport } = open();
    init(transport);
    transport.deliver({ type: 'set_mode', mode: 'read' });
    expect(document.querySelector('.hc-app')?.getAttribute('data-editing')).toBe('false');
    expect(screen.queryByRole('button', { name: 'Add node' })).toBeNull();
    transport.deliver({ type: 'set_mode', mode: 'edit' });
    expect(screen.getByRole('button', { name: 'Add node' })).toBeTruthy();
  });

  it('is read only under the list engine even in edit mode', () => {
    const { transport } = open({ list: true });
    init(transport);
    expect(transport.ofType('ready')[0]).toMatchObject({ engine: 'list', engine_version: '1' });
    expect(document.querySelector('.hc-app')?.getAttribute('data-editing')).toBe('false');
    expect(screen.getByTestId('list-engine')).toBeTruthy();
  });
});

describe('editing from the toolbar', () => {
  it('adds a node, a note and a group as create operations in one debounced batch', () => {
    const { transport, controller } = open();
    init(transport);
    // A new element is selected, which turns the tools into its actions.
    tap('Add node');
    tap('Clear selection');
    tap('Add note');
    tap('Clear selection');
    tap('Add group');
    expect(elements(controller)).toHaveLength(19);
    expect(transport.ofType('ops')).toEqual([]);
    tick(300);
    const batches = transport.ofType('ops');
    expect(batches).toHaveLength(1);
    expect(batches[0]).toMatchObject({ local_seq: 1, base_revision: 4 });
    const ops = batches[0]?.ops as { op: string; element: CanvasElement }[];
    expect(ops.map((o) => [o.op, o.element.kind])).toEqual([
      ['create', 'node'],
      ['create', 'note'],
      ['create', 'group'],
    ]);
    for (const o of ops) {
      expect(o.element.id).toMatch(/^[a-z][a-z0-9_]{0,47}$/);
      expect(Object.keys(o.element).sort()).toEqual(['h', 'id', 'kind', 'label', 'w', 'x', 'y']);
    }
  });

  it('adds a live card with its ref', () => {
    const { transport, controller } = open();
    init(transport);
    tap('Add live card');
    // The manual way stays, behind "Other".
    expect(screen.queryByLabelText('Its id')).toBeNull();
    tap('Other: type an id');
    fireEvent.change(screen.getByLabelText('Its id'), { target: { value: 'thr_new' } });
    fireEvent.change(screen.getByLabelText('Label (optional)'), { target: { value: 'New thread' } });
    tap('Add card');
    const card = elements(controller).at(-1);
    expect(card).toMatchObject({ kind: 'card', label: 'New thread', ref: { kind: 'thread', id: 'thr_new' } });
    expect(document.querySelector(`[data-element-id="${card?.id}"]`)?.className).toContain('is-stale');
  });

  it('offers what the app says this chat has for a live card, and adds the one picked', () => {
    const { transport, controller } = open();
    init(transport);
    tap('Add live card');
    const request = transport.ofType('ref_options_request');
    expect(request).toEqual([{ v: 1, channel: CHANNEL, type: 'ref_options_request', id: expect.any(String) }]);
    expect(screen.getByText(/Looking for what this chat has/)).toBeTruthy();
    // An answer to another request is not used.
    transport.deliver({ type: 'ref_options', id: 'someone-else', options: [{ kind: 'thread', id: 'x', title: 'Not mine' }] });
    expect(screen.queryByText('Not mine')).toBeNull();
    transport.deliver({
      type: 'ref_options',
      id: request[0]?.id,
      options: [
        { kind: 'thread', id: 'sa-0-1a2b3c4d', title: 'Fix the model picker' },
        { kind: 'session', id: 'sess_9', title: 'This chat' },
      ],
    });
    expect(screen.getByRole('button', { name: 'Add a card for Chat: This chat' })).toBeTruthy();
    tap('Add a card for Thread: Fix the model picker');
    const card = elements(controller).at(-1);
    expect(card).toMatchObject({
      kind: 'card',
      label: 'Fix the model picker',
      ref: { kind: 'thread', id: 'sa-0-1a2b3c4d' },
    });
    expect(screen.queryByRole('dialog')).toBeNull();
  });

  it('says so when the chat has nothing to offer, and still allows an id', () => {
    const { transport } = open();
    init(transport);
    tap('Add live card');
    transport.deliver({ type: 'ref_options', id: transport.ofType('ref_options_request')[0]?.id, options: [] });
    expect(screen.getByText('This chat has no threads to show yet.')).toBeTruthy();
    tap('Other: type an id');
    expect(screen.getByLabelText('Its id')).toBeTruthy();
  });

  it('puts new elements in free space near the middle, never on top of another', () => {
    const { transport, controller } = open();
    init(transport);
    const before = elements(controller).length;
    for (let i = 0; i < 6; i += 1) {
      tap(i % 2 === 0 ? 'Add node' : 'Add note');
      tap('Clear selection');
    }
    const all = elements(controller).filter((el) => el.kind !== 'edge' && el.kind !== 'group');
    expect(elements(controller)).toHaveLength(before + 6);
    const box = (el: CanvasElement) => ({ x: el.x as number, y: el.y as number, w: el.w as number, h: el.h as number });
    for (const added of elements(controller).slice(before)) {
      const a = box(added);
      for (const other of all) {
        if (other.id === added.id || typeof other.x !== 'number') continue;
        const b = box(other);
        const apart = a.x >= b.x + b.w || b.x >= a.x + a.w || a.y >= b.y + b.h || b.y >= a.y + a.h;
        expect(apart, `${added.id} overlaps ${other.id}`).toBe(true);
      }
    }
  });

  it('offers Ask and Thread for a node and a note, and Open only for a card', () => {
    const { transport, controller } = open();
    init(transport);
    act(() => controller.store.select(['n_start']));
    expect(screen.queryByRole('button', { name: 'Open what this card shows' })).toBeNull();
    tap('Ask about this');
    tap('Start a thread from this');
    expect(transport.ofType('action')).toMatchObject([
      { name: 'ask_about', element_id: 'n_start' },
      { name: 'start_thread', element_id: 'n_start' },
    ]);
    const edge = elements(controller).find((el) => el.kind === 'edge');
    act(() => controller.store.select([edge?.id ?? '']));
    expect(screen.queryByRole('button', { name: 'Ask about this' })).toBeNull();
  });

  it('floats the create tools, and turns them into a selection action mode', () => {
    const { transport, controller } = open();
    init(transport);
    const tools = screen.getByRole('toolbar', { name: 'Canvas tools' });
    expect(tools.className).toContain('hc-float');
    // Node, Note, Group, Card, Image, then Select more after a divider.
    const names = Array.from(tools.querySelectorAll('button')).map((b) => b.getAttribute('aria-label'));
    expect(names).toEqual(['Add node', 'Add note', 'Add group', 'Add live card', 'Place an image, 0 waiting', 'Select more than one']);
    expect(tools.querySelector('.hc-vdiv')).not.toBeNull();
    expect(screen.queryByRole('toolbar', { name: 'Selection' })).toBeNull();

    act(() => controller.store.select(['n_start']));
    // The create tools give way to the selection's actions.
    expect(screen.queryByRole('toolbar', { name: 'Canvas tools' })).toBeNull();
    const bar = screen.getByRole('toolbar', { name: 'Selection' });
    expect(bar.querySelector('.hc-selname')?.textContent).toBe('Start');
    const ask = screen.getByRole('button', { name: 'Ask about this' });
    expect(ask.className).toContain('hc-tonal');
    expect(ask.textContent).toBe('Ask');
    for (const name of ['Start a thread from this', 'Edit', 'Delete', 'Clear selection', 'Select more than one']) {
      expect(screen.getByRole('button', { name })).toBeTruthy();
    }
    // Fit stays.
    expect(screen.getByRole('button', { name: 'Show the whole canvas' })).toBeTruthy();
    tap('Clear selection');
    expect(screen.getByRole('toolbar', { name: 'Canvas tools' })).toBeTruthy();
  });

  it('keeps Select more in the selection mode, pressed when on', () => {
    const { transport, controller } = open();
    init(transport);
    tap('Select more than one');
    act(() => controller.store.select(['n_fix', 'c_thread']));
    const toggle = screen.getByRole('button', { name: 'Select more than one' });
    expect(toggle.getAttribute('aria-pressed')).toBe('true');
    expect(screen.getByRole('toolbar', { name: 'Selection' }).querySelector('.hc-selname')?.textContent).toBe('2 selected');
    expect(screen.getByRole('button', { name: 'Connect' })).toBeTruthy();
    expect(screen.queryByRole('button', { name: 'Ask about this' })).toBeNull();
  });

  it('keeps the floating controls clear of what the app covers', () => {
    const { transport, controller } = open();
    init(transport);
    const setInsets = vi.spyOn(controller.engine, 'setInsets');
    transport.deliver({ type: 'insets', top: 56, right: 0, bottom: 240, left: 0 });
    expect(controller.store.getState().insets).toEqual({ top: 56, right: 0, bottom: 240, left: 0 });
    expect(setInsets).toHaveBeenLastCalledWith({ top: 56, right: 0, bottom: 240, left: 0 });
    const root = document.documentElement;
    expect(root.style.getPropertyValue('--inset-bottom')).toBe('240px');
    expect(root.style.getPropertyValue('--inset-top')).toBe('56px');
    // A malformed one is refused and reported.
    transport.deliver({ type: 'insets', top: -1, right: 0, bottom: 0, left: 0 });
    expect(transport.ofType('error').at(-1)?.message).toMatch(/insets top/);
    expect(controller.store.getState().insets.top).toBe(56);
  });

  it('tells the app while a dialog is open, and closes it on back', () => {
    const { transport } = open();
    init(transport);
    tap('Add live card');
    expect(transport.ofType('ui_state')).toEqual([{ v: 1, channel: CHANNEL, type: 'ui_state', dialog: true }]);
    transport.deliver({ type: 'back' });
    expect(screen.queryByRole('dialog')).toBeNull();
    expect(transport.ofType('ui_state').at(-1)).toMatchObject({ dialog: false });
    // Back with nothing open changes nothing.
    transport.deliver({ type: 'back' });
    expect(transport.ofType('ui_state')).toHaveLength(2);
  });

  it('keeps Fit outside the scrolling tools', () => {
    const { transport } = open();
    init(transport);
    const fit = screen.getByRole('button', { name: 'Show the whole canvas' });
    expect(fit.closest('.hc-tools')).toBeNull();
    expect(screen.getByRole('button', { name: 'Add node' }).closest('.hc-tools')).not.toBeNull();
  });

  it('edits a label through the explicit Edit button', () => {
    const { transport, controller } = open();
    init(transport);
    act(() => controller.store.select(['n_start']));
    tap('Edit');
    fireEvent.change(screen.getByLabelText('Label'), { target: { value: 'Begin <b>here</b>' } });
    fireEvent.change(screen.getByLabelText('Tone'), { target: { value: 'ok' } });
    tap('Save');
    tick(300);
    expect(transport.ofType('ops')[0]?.ops).toEqual([
      { op: 'update', id: 'n_start', patch: { label: 'Begin <b>here</b>', tone: 'ok' } },
    ]);
    const drawn = document.querySelector('[data-element-id="n_start"]');
    expect(drawn?.textContent).toContain('Begin <b>here</b>');
    expect(drawn?.querySelector('b')).toBeNull();
  });

  it('deletes the selection with an explicit button; edges cascade', () => {
    const { transport, controller } = open();
    init(transport);
    act(() => controller.store.select(['n_check', 'e_check_ship']));
    tap('Delete');
    tick(300);
    expect(transport.ofType('ops')[0]?.ops).toEqual([{ op: 'delete', id: 'n_check' }]);
    expect(elements(controller).map((el) => el.id)).not.toEqual(
      expect.arrayContaining(['n_check', 'e_start_check', 'e_check_ship', 'e_check_fix']),
    );
    expect(controller.store.getState().selection).toEqual([]);
  });

  it('connects two selected elements, first to second', () => {
    const { transport, controller } = open();
    init(transport);
    act(() => controller.store.select(['n_fix', 'c_thread']));
    tap('Connect');
    tick(300);
    const ops = transport.ofType('ops')[0]?.ops as Record<string, unknown>[];
    expect(ops).toHaveLength(1);
    expect(ops[0]).toMatchObject({ op: 'connect', source: 'n_fix', target: 'c_thread' });
    expect(elements(controller).at(-1)).toMatchObject({ kind: 'edge', source: 'n_fix', target: 'c_thread' });
  });

  it('places an image the app supplies and attaches a note to it', () => {
    const { transport, controller } = open();
    init(transport);
    expect(controller.unplacedImages()).toEqual([]);
    transport.deliver({ type: 'image', image_id: 'img_extra_2', data_url: sampleImages().img_extra_2 });
    expect(screen.getByRole('button', { name: 'Place an image, 1 waiting' })).toBeTruthy();
    tap(/Place an image/);
    tap('Place image 1');
    const image = elements(controller).at(-1);
    expect(image).toMatchObject({ kind: 'image', image_id: 'img_extra_2' });
    expect(controller.unplacedImages()).toEqual([]);
    expect(controller.store.getState().selection).toEqual([image?.id]);
    tap('Attach a note to this image');
    expect(elements(controller).at(-1)).toMatchObject({ kind: 'note', parent: image?.id });
  });

  it('refuses an edit over a limit with a notice and sends nothing', () => {
    const { transport, controller } = open();
    const doc = sampleDocument();
    for (let i = doc.elements.length; i < 500; i++) {
      doc.elements.push({ id: `n_fill${i}`, kind: 'hologram', label: '' });
    }
    init(transport, { document: doc });
    tap('Add node');
    expect(elements(controller)).toHaveLength(500);
    expect(screen.getByRole('status').textContent).toMatch(/at most 500 elements/);
    tick(1000);
    expect(transport.ofType('ops')).toEqual([]);
  });
});

describe('sync with the app', () => {
  it('shows a notice on reject, replaces the document and keeps the surviving selection', () => {
    const { transport, controller } = open();
    init(transport);
    tap('Add node');
    const mine = elements(controller).at(-1)?.id ?? '';
    act(() => controller.store.select([mine, 'n_ship']));
    tick(300);
    transport.deliver({ type: 'reject', local_seq: 1, reason: 'stale_revision', document: sampleDocument(), revision: 6 });
    expect(elements(controller)).toEqual(sampleDocument().elements);
    expect(controller.store.getState().selection).toEqual(['n_ship']);
    expect(controller.store.getState().revision).toBe(6);
    expect(screen.getByRole('status').textContent).toMatch(/not saved/);
    expect(document.querySelector(`[data-element-id="${mine}"]`)).toBeNull();
    tick(5000);
    expect(screen.getByRole('status').textContent).toBe('');
  });

  it('draws remote operations and does not send them back', () => {
    const { transport } = open();
    init(transport);
    transport.deliver({
      type: 'apply',
      revision: 5,
      ops: [{ op: 'create', element: { id: 'n_agent', kind: 'node', label: 'From the agent', x: 0, y: 0, w: 100, h: 40 } }],
    });
    expect(document.querySelector('[data-element-id="n_agent"]')?.textContent).toContain('From the agent');
    tick(2000);
    expect(transport.ofType('ops')).toEqual([]);
  });

  it('sends selection with labels and a select hint selects', () => {
    const { transport, controller } = open();
    init(transport);
    transport.deliver({ type: 'hint', select: ['n_start', 'c_thread'] });
    expect(controller.store.getState().selection).toEqual(['n_start', 'c_thread']);
    expect(transport.ofType('selection').at(-1)).toMatchObject({ ids: ['n_start', 'c_thread'], labels: ['Start', 'Model picker'] });
    expect(document.querySelector('[data-element-id="n_start"]')?.className).toContain('is-selected');
  });

  it('answers export_request with the engine picture, shrinking until it fits one message', async () => {
    vi.useRealTimers();
    const { transport, controller } = open();
    init(transport);
    const sides: number[] = [];
    vi.spyOn(controller.engine, 'exportPng').mockImplementation((side: number) => {
      sides.push(side);
      return Promise.resolve(`data:image/png;base64,${'A'.repeat(side > 1024 ? 600000 : 1000)}`);
    });
    await act(async () => {
      transport.deliver({ type: 'export_request', id: 'exp-1' });
      await new Promise((r) => setTimeout(r, 20));
    });
    expect(sides).toEqual([2048, 1024]);
    const result = transport.ofType('export_result');
    expect(result).toHaveLength(1);
    expect(result[0]).toMatchObject({ id: 'exp-1' });
    expect(String(result[0]?.png_data_url).startsWith('data:image/png;base64,')).toBe(true);
  });
});

describe('theme and accessibility', () => {
  it('maps theme colours to CSS variables, light and dark, with text scale and reduced motion', () => {
    const { transport } = open();
    const root = document.documentElement;
    init(transport, { theme: lightTheme() });
    expect(root.style.getPropertyValue('--c-primary')).toBe('#65558f');
    expect(root.style.getPropertyValue('--c-surface-container')).toBe('#f2ecf4');
    expect(root.dataset.dark).toBe('false');
    expect(root.dataset.reduceMotion).toBe('false');
    transport.deliver({ type: 'theme', theme: { ...darkTheme(), text_scale: 1.5 } });
    expect(root.style.getPropertyValue('--c-primary')).toBe('#cfbdfe');
    expect(root.style.getPropertyValue('--c-surface')).toBe('#000000');
    expect(root.style.getPropertyValue('--text-scale')).toBe('1.5');
    expect(root.dataset.dark).toBe('true');
    expect(root.dataset.reduceMotion).toBe('true');
    expect(document.querySelector('.react-flow')?.className).toContain('dark');
  });

  it('keeps a text summary of counts and selection in a live region', () => {
    const { transport, controller } = open();
    init(transport);
    const summary = screen.getByTestId('summary');
    expect(summary.getAttribute('aria-live')).toBe('polite');
    expect(summary.textContent).toBe('Canvas, editing. 12 elements, 4 connections. Nothing selected.');
    act(() => controller.store.select(['n_start', 'c_thread']));
    expect(summary.textContent).toBe('Canvas, editing. 12 elements, 4 connections. Selected: Start, Model picker.');
  });

  it('gives every control an accessible name', () => {
    const { transport, controller } = open();
    init(transport);
    const check = (atLeast: number) => {
      const controls = document.querySelectorAll('button, input, select, textarea, progress');
      expect(controls.length).toBeGreaterThan(atLeast);
      for (const control of controls) {
        const name =
          control.getAttribute('aria-label') ||
          control.textContent?.trim() ||
          (control.closest('label')?.textContent ?? '').trim();
        expect(name, control.outerHTML.slice(0, 120)).not.toBe('');
      }
    };
    check(6);
    act(() => controller.store.select(['c_thread']));
    check(6);
  });
});
