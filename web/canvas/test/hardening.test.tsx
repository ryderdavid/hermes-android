/**
 * Robustness against hostile or broken input: keys named after things every
 * object has, the contract's limits on what arrives, `set_engine_data`, a
 * render error, and the bundle check's URL allow-list.
 */
import { act, fireEvent, render, screen } from '@testing-library/react';
import { useState } from 'react';
import { afterEach, describe, expect, it, vi } from 'vitest';
import { CONTENT_SECURITY_POLICY, isKnownInertUrl } from '../scripts/bundle-allowlist.mjs';
import { decodeInbound } from '../src/bridge/bridge';
import type { InboundMessage, OutboundMessage } from '../src/bridge/messages';
import { validateDocument, validateOp } from '../src/bridge/validate';
import { ListEngine } from '../src/engine/list/ListEngine';
import { nodeTypeFor, PLACEHOLDER_TYPE } from '../src/engine/reactflow/mapping';
import { cardView, defaultSize } from '../src/model/geometry';
import { newElementId } from '../src/model/ids';
import { LIMITS } from '../src/model/limits';
import { applyOps, applyOpsLenient } from '../src/model/ops';
import { jsonProblem, own } from '../src/model/safe';
import type { CanvasDocument, CanvasElement, DocOp } from '../src/model/types';
import { CanvasStore } from '../src/sync/store';
import { App } from '../src/ui/App';
import { ErrorBoundary } from '../src/ui/ErrorBoundary';
import { CHANNEL, envelope, initBody, sampleDocument } from './fixtures';
import { makeController, mountEngine, sampleInput } from './helpers';

/** JSON text is the only way to get an own key named `__proto__`, as a message would. */
const parse = (text: string): Record<string, unknown> => JSON.parse(text) as Record<string, unknown>;
const INHERITED = ['__proto__', 'constructor', 'prototype', 'toString', 'hasOwnProperty', 'valueOf'];

function decode(body: Record<string, unknown>) {
  return decodeInbound(envelope(body), CHANNEL);
}

function inbound(body: Record<string, unknown>): InboundMessage {
  const decoded = decode(body);
  if (!decoded.ok) throw new Error(`refused: ${decoded.detail}`);
  return decoded.message;
}

function setup() {
  const sent: OutboundMessage[] = [];
  const store = new CanvasStore({ send: (m) => (sent.push(m), true), debounceMs: 300 });
  store.handle(inbound(initBody()));
  return { store, sent };
}

afterEach(() => vi.useRealTimers());

describe('lookups keyed by document or message data', () => {
  it.each(INHERITED)('treat the kind "%s" as an unknown kind', (kind) => {
    expect(defaultSize(kind)).toEqual({ w: 160, h: 64 });
    expect(nodeTypeFor(kind)).toBe(PLACEHOLDER_TYPE);
    expect(newElementId({ schema: 1, elements: [] }, kind)).toMatch(/^x_[a-z0-9]{10}$/);
  });

  it.each(INHERITED)('find no fact, label or image under "%s"', (key) => {
    expect(own({}, key)).toBeUndefined();
    const card: CanvasElement = { id: key, kind: 'card', label: '' };
    expect(cardView(card, {}).hasFacts).toBe(false);
    const { store } = setup();
    expect(store.labelOf(key)).toBe('');
  });

  it.each(INHERITED)('show the general text for a reject whose reason is "%s"', (reason) => {
    const { store } = setup();
    store.handle(inbound({ type: 'reject', local_seq: 1, reason, document: sampleDocument(), revision: 5 }));
    expect(store.getState().notice?.text).toBe('Your last change was not saved.');
  });

  it('exporting orders elements of any kind without reading inherited properties', async () => {
    const { exportLayout } = await import('../src/export/raster');
    const doc: CanvasDocument = {
      schema: 1,
      elements: [
        { id: 'a', kind: 'constructor', label: '', x: 0, y: 0, w: 10, h: 10 },
        { id: 'b', kind: '__proto__', label: '', x: 20, y: 0, w: 10, h: 10 },
      ],
    };
    expect(exportLayout(doc, 256).width).toBeGreaterThan(0);
  });
});

describe('keys named __proto__, constructor or prototype', () => {
  const element = (extra: string) => parse(`{"id":"a","kind":"node","label":"A"${extra}}`);
  const doc = (el: Record<string, unknown>) => ({ schema: 1, elements: [el] });

  const refused: [string, Record<string, unknown>][] = [
    ['an element field', initBody({ document: doc(element(',"__proto__":{"x":1}')) })],
    ['an element field named constructor', initBody({ document: doc(element(',"constructor":1')) })],
    ['element data', initBody({ document: doc(element(',"data":{"__proto__":{"polluted":true}}')) })],
    ['nested element data', initBody({ document: doc(element(',"data":{"a":[{"prototype":1}]}')) })],
    ['an unknown element field, nested', initBody({ document: doc(element(',"extra":{"deep":{"constructor":{}}}')) })],
    ['the document itself', initBody({ document: parse('{"schema":1,"elements":[],"__proto__":{"elements":[]}}') })],
    ['engine_data', initBody({ document: parse('{"schema":1,"elements":[],"engine_data":{"data":{"__proto__":{}}}}') })],
    ['a facts id', initBody({ facts: parse('{"__proto__":{"title":"x"}}') })],
    ['a facts id named constructor', { type: 'facts', facts: parse('{"constructor":{"title":"x"}}') }],
    ['a fact field', { type: 'facts', facts: parse('{"thread_a":{"__proto__":{"stale":false}}}') }],
    ['an update patch', { type: 'apply', revision: 5, ops: [parse('{"op":"update","id":"n_start","patch":{"__proto__":{"x":1}}}')] }],
    ['a nested patch value', { type: 'apply', revision: 5, ops: [parse('{"op":"update","id":"n_start","patch":{"data":{"constructor":1}}}')] }],
    ['a created element', { type: 'apply', revision: 5, ops: [{ op: 'create', element: element(',"prototype":{}') }] }],
    ['a set_engine_data block', { type: 'apply', revision: 5, ops: [parse('{"op":"set_engine_data","engine_data":{"__proto__":{}}}')] }],
    ['the document of a reject', { type: 'reject', local_seq: 1, reason: 'x', revision: 5, document: doc(element(',"__proto__":{}')) }],
    ['an image id', { type: 'image', image_id: '__proto__', data_url: 'data:image/png;base64,AAAA' }],
  ];
  it.each(refused)('refuses the whole message when it is %s', (_name, body) => {
    const decoded = decode(body);
    expect(decoded.ok).toBe(false);
    if (!decoded.ok) expect(decoded.reason).toBe('bad_shape');
  });

  it('a local patch cannot replace an element\'s prototype', () => {
    const before = sampleDocument();
    const patch = parse('{"__proto__":{"polluted":"yes"},"label":"New"}');
    const result = applyOps(before, [{ op: 'update', id: 'n_start', patch }]);
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.error.reason).toBe('invalid_op');
    const lenient = applyOpsLenient(before, [{ op: 'update', id: 'n_start', patch }]);
    expect(lenient.skipped).toHaveLength(1);
    const el = lenient.document.elements.find((e) => e.id === 'n_start') as CanvasElement;
    expect(Object.getPrototypeOf(el)).toBe(Object.prototype);
    expect((el as Record<string, unknown>).polluted).toBeUndefined();
    expect(({} as Record<string, unknown>).polluted).toBeUndefined();
  });

  it('a local create or engine block with such a key is an invalid operation', () => {
    const el = parse('{"id":"zz","kind":"node","label":"","data":{"__proto__":{}}}') as unknown as CanvasElement;
    const created = applyOps(sampleDocument(), [{ op: 'create', element: el }]);
    expect(created.ok).toBe(false);
    const block = applyOps(sampleDocument(), [{ op: 'set_engine_data', engine_data: parse('{"constructor":1}') }]);
    expect(block.ok).toBe(false);
  });

  it('ordinary keys that merely contain those words are kept', () => {
    const el = element(',"data":{"proto":1,"constructor_name":"x","my__proto__":2}');
    expect(decode(initBody({ document: doc(el) })).ok).toBe(true);
  });
});

describe('the contract limits on what arrives', () => {
  const nested = (depth: number): unknown => {
    let value: unknown = 1;
    for (let i = 0; i < depth; i++) value = { a: value };
    return value;
  };
  const node = (id: string, extra: Record<string, unknown> = {}) => ({ id, kind: 'node', label: '', ...extra });

  it('refuses a document with more than 500 elements and accepts 500', () => {
    const make = (n: number) => ({ schema: 1, elements: Array.from({ length: n }, (_, i) => node(`n${i}`)) });
    expect(validateDocument(make(LIMITS.elements)).ok).toBe(true);
    expect(validateDocument(make(LIMITS.elements + 1)).ok).toBe(false);
  });

  it('refuses a label over 500 characters, counted in characters', () => {
    const doc = (label: string) => ({ schema: 1, elements: [node('a', { label })] });
    expect(validateDocument(doc('é'.repeat(500))).ok).toBe(true);
    expect(validateDocument(doc('😀'.repeat(500))).ok).toBe(true);
    expect(validateDocument(doc('x'.repeat(501))).ok).toBe(false);
  });

  it('refuses element data over 2048 bytes', () => {
    const doc = (text: string) => ({ schema: 1, elements: [node('a', { data: { text } })] });
    expect(validateDocument(doc('x'.repeat(2000))).ok).toBe(true);
    expect(validateDocument(doc('x'.repeat(2048))).ok).toBe(false);
  });

  it('refuses a document over 262144 bytes', () => {
    const big = { schema: 1, elements: [], engine_data: { engine: 'other', version: '1', data: { blob: 'x'.repeat(LIMITS.document_bytes) } } };
    expect(validateDocument(big).ok).toBe(false);
  });

  it('refuses nesting deeper than 16 levels in data, engine_data, a patch and a fact', () => {
    expect(jsonProblem(nested(LIMITS.nesting_depth))).toBeNull();
    expect(jsonProblem(nested(LIMITS.nesting_depth + 1))).toMatch(/nested deeper/);
    expect(validateDocument({ schema: 1, elements: [node('a', { data: nested(12) })] }).ok).toBe(true);
    expect(validateDocument({ schema: 1, elements: [node('a', { data: nested(30) })] }).ok).toBe(false);
    expect(validateDocument({ schema: 1, elements: [], engine_data: nested(30) }).ok).toBe(false);
    expect(validateOp({ op: 'update', id: 'a', patch: { data: nested(30) } }).ok).toBe(false);
    expect(validateOp({ op: 'set_engine_data', engine_data: nested(30) }).ok).toBe(false);
    expect(decode({ type: 'facts', facts: { thread_a: { extra: nested(30) } } }).ok).toBe(false);
  });

  it('applies the label and data limits to operations that arrive', () => {
    const long = 'x'.repeat(LIMITS.label_chars + 1);
    expect(validateOp({ op: 'create', element: node('a', { label: long }) }).ok).toBe(false);
    expect(validateOp({ op: 'update', id: 'a', patch: { label: long } }).ok).toBe(false);
    expect(validateOp({ op: 'update', id: 'a', patch: { data: { text: 'x'.repeat(2048) } } }).ok).toBe(false);
    expect(validateOp({ op: 'connect', id: 'e', source: 'a', target: 'b', label: long }).ok).toBe(false);
    expect(validateOp({ op: 'update', id: 'a', patch: { label: 'ok', data: null } }).ok).toBe(true);
  });

  it('refuses an apply with more than 200 operations', () => {
    const ops = Array.from({ length: LIMITS.ops_per_batch + 1 }, () => ({ op: 'delete', id: 'a' }));
    expect(decode({ type: 'apply', revision: 5, ops }).ok).toBe(false);
    expect(decode({ type: 'apply', revision: 5, ops: ops.slice(1) }).ok).toBe(true);
  });

  it('still accepts the sample document, whose engine_data is foreign', () => {
    expect(decode(initBody()).ok).toBe(true);
  });
});

describe('set_engine_data', () => {
  const block = { engine: 'reactflow', version: '12', data: { viewport: { x: 1, y: 2, zoom: 1.5 } } };

  it('replaces the block whole, removes it on null, and touches no element', () => {
    const before = sampleDocument();
    const set = applyOps(before, [{ op: 'set_engine_data', engine_data: block }]);
    if (!set.ok) throw new Error(set.error.message);
    expect(set.document.engine_data).toEqual(block);
    expect(set.changed).toEqual([]);
    set.document.elements.forEach((el, i) => expect(el).toBe(before.elements[i]));
    expect(before.engine_data).toEqual(sampleDocument().engine_data);
    const removed = applyOps(set.document, [{ op: 'set_engine_data', engine_data: null }]);
    if (!removed.ok) throw new Error(removed.error.message);
    expect(Object.hasOwn(removed.document, 'engine_data')).toBe(false);
  });

  it('other operations keep a foreign block as the very same object', () => {
    const before = sampleDocument();
    const result = applyOps(before, [{ op: 'update', id: 'n_start', patch: { x: 1 } }]);
    if (!result.ok) throw new Error(result.error.message);
    expect(result.document.engine_data).toBe(before.engine_data);
  });

  it('refuses anything but an object or null', () => {
    for (const bad of [[], 'x', 3, true]) {
      expect(validateOp({ op: 'set_engine_data', engine_data: bad }).ok).toBe(false);
      const local = applyOps(sampleDocument(), [{ op: 'set_engine_data', engine_data: bad } as unknown as DocOp]);
      expect(local.ok).toBe(false);
    }
    expect(validateOp({ op: 'set_engine_data' }).ok).toBe(false);
    expect(validateOp({ op: 'set_engine_data', engine_data: null }).ok).toBe(true);
  });

  it('counts toward the document size limit', () => {
    const huge = { engine: 'x', version: '1', data: { blob: 'x'.repeat(LIMITS.document_bytes) } };
    const result = applyOps(sampleDocument(), [{ op: 'set_engine_data', engine_data: huge }]);
    expect(result.ok).toBe(false);
    if (!result.ok) expect(result.error.limit).toBe('document_bytes');
  });

  it('arrives in an apply batch beside an edit, and is not echoed back', () => {
    vi.useFakeTimers();
    const { store, sent } = setup();
    store.handle(
      inbound({
        type: 'apply',
        revision: 5,
        ops: [
          { op: 'update', id: 'n_start', patch: { x: 77 } },
          { op: 'set_engine_data', engine_data: block },
        ],
      }),
    );
    vi.advanceTimersByTime(1000);
    const state = store.getState();
    expect(state.document.engine_data).toEqual(block);
    expect(state.document.elements.find((el) => el.id === 'n_start')?.x).toBe(77);
    expect(state.revision).toBe(5);
    expect(sent.filter((m) => m.type === 'ops' || m.type === 'error')).toEqual([]);
  });

  it('is sent by the store as an ordinary batch, newest block only', () => {
    vi.useFakeTimers();
    const { store, sent } = setup();
    expect(store.setEngineData({ engine: 'reactflow', version: '12', data: { n: 1 } })).toBe(true);
    expect(store.setEngineData(block)).toBe(true);
    expect(store.getState().document.engine_data).toEqual(block);
    vi.advanceTimersByTime(300);
    const batches = sent.filter((m): m is Extract<OutboundMessage, { type: 'ops' }> => m.type === 'ops');
    expect(batches).toHaveLength(1);
    expect(batches[0]?.ops).toEqual([{ op: 'set_engine_data', engine_data: block }]);
    expect(batches[0]?.base_revision).toBe(4);
    store.handle(inbound({ type: 'ack', local_seq: 1, revision: 5 }));
    expect(store.setEngineData(null)).toBe(true);
    expect(Object.hasOwn(store.getState().document, 'engine_data')).toBe(false);
  });

  it('is refused in read mode', () => {
    const sent: OutboundMessage[] = [];
    const store = new CanvasStore({ send: (m) => (sent.push(m), true) });
    store.handle(inbound(initBody({ mode: 'read' })));
    expect(store.setEngineData(block)).toBe(false);
    expect(store.getState().document.engine_data).toEqual(sampleDocument().engine_data);
  });
});

describe('a render error', () => {
  function Fragile({ fail }: { fail: { now: boolean } }) {
    if (fail.now) throw new Error('boom <b>label text</b>');
    return <p>drawn</p>;
  }

  it('shows a recoverable state instead of nothing, and reports once', () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    const fail = { now: true };
    const onError = vi.fn();
    render(
      <ErrorBoundary onError={onError}>
        <Fragile fail={fail} />
      </ErrorBoundary>,
    );
    expect(screen.getByRole('alert').textContent).toContain('The canvas could not be drawn.');
    expect(onError).toHaveBeenCalledTimes(1);
    // Still broken: the retry state comes back.
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(screen.getByRole('alert')).toBeTruthy();
    fail.now = false;
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(screen.queryByRole('alert')).toBeNull();
    expect(screen.getByText('drawn')).toBeTruthy();
  });

  it('around the page: the app is told once, and retrying draws the stored document again', () => {
    vi.useFakeTimers();
    vi.spyOn(console, 'error').mockImplementation(() => {});
    const { controller, transport } = makeController({ engine: new ListEngine() });
    const fail = { now: false };
    function Page() {
      const [, poke] = useState(0);
      return (
        <>
          <button type="button" onClick={() => poke((n) => n + 1)}>
            poke
          </button>
          <Fragile fail={fail} />
          <App controller={controller} />
        </>
      );
    }
    render(
      <ErrorBoundary onError={() => controller.reportRenderError()}>
        <Page />
      </ErrorBoundary>,
    );
    transport.deliver(initBody());
    act(() => void controller.store.edit([{ op: 'update', id: 'n_start', patch: { label: 'Kept through the error' } }]));
    expect(screen.getAllByText('Kept through the error').length).toBeGreaterThan(0);

    fail.now = true;
    fireEvent.click(screen.getByRole('button', { name: 'poke' }));
    expect(screen.getByRole('alert')).toBeTruthy();
    expect(screen.queryByText('Kept through the error')).toBeNull();
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(screen.getByRole('alert')).toBeTruthy();
    expect(transport.ofType('error')).toEqual([
      { v: 1, channel: CHANNEL, type: 'error', message: 'render: the canvas could not be drawn' },
    ]);

    fail.now = false;
    fireEvent.click(screen.getByRole('button', { name: 'Try again' }));
    expect(screen.queryByRole('alert')).toBeNull();
    // The engine was moved to the new page element and shows the edited document.
    expect(screen.getAllByText('Kept through the error').length).toBeGreaterThan(0);
    expect(transport.ofType('ready')).toHaveLength(1);
    act(() => controller.dispose());
  });

  it('inside an engine: its own view shows the retry state and tells the host', () => {
    vi.spyOn(console, 'error').mockImplementation(() => {});
    const engine = new ListEngine();
    const mounted = mountEngine(engine, sampleInput());
    const renderError = vi.fn();
    mounted.host.renderError = renderError;
    // A document the view cannot draw: an element that is not an object.
    const broken = { schema: 1, elements: [null] } as unknown as CanvasDocument;
    act(() => engine.setDocument(broken, { cause: 'init', ops: [] }));
    expect(mounted.container.querySelector('[data-testid="render-error"]')).not.toBeNull();
    expect(renderError).toHaveBeenCalledTimes(1);
    act(() => engine.setDocument(sampleDocument(), { cause: 'init', ops: [] }));
    act(() => fireEvent.click(mounted.container.querySelector('button') as HTMLButtonElement));
    expect(mounted.container.querySelector('[data-testid="render-error"]')).toBeNull();
    expect(mounted.container.textContent).toContain('Start');
    mounted.unmount();
  });
});

describe('the bundle check', () => {
  it('accepts the links the bundle is known to carry as text', () => {
    for (const url of [
      'https://reactflow.dev',
      'https://reactflow.dev/',
      'https://reactflow.dev/error#002',
      'https://reactflow.dev?x=1',
      'https://react.dev/errors/418',
      'http://www.w3.org/2000/svg',
      'https://${e}flow.dev/error',
    ]) {
      expect(isKnownInertUrl(url), url).toBe(true);
    }
  });

  it('does not accept a host that only starts like an allowed one', () => {
    for (const url of [
      'https://reactflow.dev.evil.com',
      'https://reactflow.dev.evil.com/',
      'https://reactflow.dev@evil.com',
      'https://reactflow.dev:8443/',
      'https://reactflow.developer.example/',
      'https://reactflow.dev-evil.com/x',
      'http://reactflow.dev/',
      'https://react.dev.evil.com/errors/1',
      'https://react.dev/',
      'http://www.w3.org.evil.com/',
      'https://evil.com/?https://reactflow.dev/',
    ]) {
      expect(isKnownInertUrl(url), url).toBe(false);
    }
  });

  it('expects a policy with Trusted Types and no blob: images', () => {
    expect(CONTENT_SECURITY_POLICY).toContain("require-trusted-types-for 'script'; trusted-types 'none'");
    expect(CONTENT_SECURITY_POLICY).toContain('img-src data:;');
    expect(CONTENT_SECURITY_POLICY).not.toContain('blob:');
    expect(CONTENT_SECURITY_POLICY).not.toContain('unsafe');
  });
});
