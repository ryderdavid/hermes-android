import { describe, expect, it, vi } from 'vitest';
import { Bridge, decodeInbound } from '../src/bridge/bridge';
import { HostObjectTransport, ParentFrameTransport, createTransport, readChannel } from '../src/bridge/transport';
import type { Transport } from '../src/bridge/transport';
import { LIMITS } from '../src/model/limits';
import { CHANNEL, envelope, initBody, lightTheme, sampleDocument } from './fixtures';

function drop(text: string): string {
  const decoded = decodeInbound(text, CHANNEL);
  return decoded.ok ? 'accepted' : decoded.reason;
}

describe('bridge envelope', () => {
  it('accepts a well-formed init', () => {
    expect(drop(envelope(initBody()))).toBe('accepted');
  });

  it('drops a wrong v', () => {
    expect(drop(JSON.stringify({ v: 2, channel: CHANNEL, type: 'set_mode', mode: 'read' }))).toBe('wrong_version');
    expect(drop(JSON.stringify({ v: '1', channel: CHANNEL, type: 'set_mode', mode: 'read' }))).toBe('wrong_version');
    expect(drop(JSON.stringify({ channel: CHANNEL, type: 'set_mode', mode: 'read' }))).toBe('wrong_version');
  });

  it('drops a wrong channel', () => {
    expect(drop(envelope({ type: 'set_mode', mode: 'read' }, 'another-document'))).toBe('wrong_channel');
    expect(drop(JSON.stringify({ v: 1, type: 'set_mode', mode: 'read' }))).toBe('wrong_channel');
  });

  it('drops an unknown type, including page-to-app types', () => {
    expect(drop(envelope({ type: 'run_script', code: 'alert(1)' }))).toBe('unknown_type');
    expect(drop(envelope({ type: 'ops', ops: [], local_seq: 1, base_revision: 1 }))).toBe('unknown_type');
    expect(drop(envelope({ type: 'ready' }))).toBe('unknown_type');
    expect(drop(envelope({}))).toBe('unknown_type');
  });

  it('drops a message over 524288 bytes, counted in UTF-8 bytes', () => {
    const big = envelope({ type: 'facts', facts: { c_thread: { title: 'x'.repeat(LIMITS.message_bytes) } } });
    expect(drop(big)).toBe('oversize');
    // Under the limit in characters, over it in bytes.
    const wide = envelope({ type: 'facts', facts: { c_thread: { title: 'é'.repeat(300000) } } });
    expect(wide.length).toBeLessThan(LIMITS.message_bytes);
    expect(drop(wide)).toBe('oversize');
  });

  it('drops what is not a JSON object', () => {
    expect(drop('not json')).toBe('not_json');
    expect(drop('[1,2]')).toBe('not_object');
    expect(drop('null')).toBe('not_object');
  });
});

describe('bridge shapes', () => {
  const bad: [string, Record<string, unknown>][] = [
    ['init without a document', initBody({ document: undefined })],
    ['init with schema 2', initBody({ document: { schema: 2, elements: [] } })],
    ['init with elements not an array', initBody({ document: { schema: 1, elements: {} } })],
    ['init with a bad element id', initBody({ document: { schema: 1, elements: [{ id: 'Bad Id', kind: 'node' }] } })],
    ['init with a duplicate id', initBody({ document: { schema: 1, elements: [{ id: 'a', kind: 'node' }, { id: 'a', kind: 'note' }] } })],
    ['init with a non-numeric x', initBody({ document: { schema: 1, elements: [{ id: 'a', kind: 'node', x: '4' }] } })],
    ['init with an edge without ends', initBody({ document: { schema: 1, elements: [{ id: 'e', kind: 'edge' }] } })],
    ['init with a non-string label', initBody({ document: { schema: 1, elements: [{ id: 'a', kind: 'node', label: { html: '<b>' } }] } })],
    ['init with a bad mode', initBody({ mode: 'admin' })],
    ['init with a fractional revision', initBody({ revision: 1.5 })],
    ['init with a negative revision', initBody({ revision: -1 })],
    ['init with a colour that is not hex', initBody({ theme: { ...lightTheme(), colors: { surface: 'url(http://x)' } } })],
    ['init with a remote image', initBody({ images: { a: 'https://example.com/a.png' } })],
    ['init with an svg image', initBody({ images: { a: 'data:image/svg+xml;base64,AAAA' } })],
    ['init with facts as a list', initBody({ facts: [] })],
    ['apply without revision', { type: 'apply', ops: [] }],
    ['apply with an unknown op', { type: 'apply', revision: 5, ops: [{ op: 'eval', code: '1' }] }],
    ['apply with a patch that changes kind', { type: 'apply', revision: 5, ops: [{ op: 'update', id: 'a', patch: { kind: 'x' } }] }],
    ['apply with too many ops', { type: 'apply', revision: 5, ops: Array.from({ length: 201 }, () => ({ op: 'delete', id: 'a' })) }],
    ['ack without local_seq', { type: 'ack', revision: 5 }],
    ['reject without a document', { type: 'reject', local_seq: 1, reason: 'stale_revision', revision: 5 }],
    ['facts with a non-boolean stale', { type: 'facts', facts: { a: { stale: 'yes' } } }],
    ['facts with a non-numeric progress', { type: 'facts', facts: { a: { progress: '0.5' } } }],
    ['hint with select not a list', { type: 'hint', select: 'n1' }],
    ['hint with zoom 0', { type: 'hint', viewport: { x: 0, y: 0, zoom: 0 } }],
    ['set_mode with a bad mode', { type: 'set_mode', mode: 'write' }],
    ['theme without colors', { type: 'theme', theme: { dark: true, text_scale: 1, reduce_motion: false } }],
    ['image with a javascript URL', { type: 'image', image_id: 'a', data_url: 'javascript:alert(1)' }],
    ['image with a prototype key', { type: 'image', image_id: '__proto__', data_url: 'data:image/png;base64,AAAA' }],
    ['export_request without id', { type: 'export_request' }],
    ['ref_options without an id', { type: 'ref_options', options: [] }],
    ['ref_options with options not a list', { type: 'ref_options', id: 'r1', options: {} }],
    ['ref_options with an unknown kind', { type: 'ref_options', id: 'r1', options: [{ kind: 'url', id: 'a', title: '' }] }],
    ['ref_options with an empty option id', { type: 'ref_options', id: 'r1', options: [{ kind: 'thread', id: '', title: '' }] }],
    ['ref_options with a title that is not text', { type: 'ref_options', id: 'r1', options: [{ kind: 'thread', id: 'a', title: 5 }] }],
    [
      'ref_options with too many options',
      { type: 'ref_options', id: 'r1', options: Array.from({ length: 101 }, (_, i) => ({ kind: 'thread', id: `t${i}`, title: '' })) },
    ],
  ];
  it.each(bad)('drops %s', (_name, body) => {
    expect(drop(envelope(body))).toBe('bad_shape');
  });

  const good: [string, Record<string, unknown>][] = [
    ['apply', { type: 'apply', revision: 5, ops: [{ op: 'delete', id: 'n_start' }, { op: 'select', ids: ['a'] }] }],
    ['ack', { type: 'ack', local_seq: 1, revision: 5 }],
    ['reject', { type: 'reject', local_seq: 1, reason: 'stale_revision', document: sampleDocument(), revision: 5 }],
    ['facts', { type: 'facts', facts: { c_thread: { status: 'done', stale: false } } }],
    ['hint', { type: 'hint', select: ['a'], viewport: { x: 1, y: 2, zoom: 1.5 } }],
    ['empty hint', { type: 'hint' }],
    ['set_mode', { type: 'set_mode', mode: 'read' }],
    ['theme', { type: 'theme', theme: lightTheme() }],
    ['image', { type: 'image', image_id: 'a', data_url: 'data:image/jpeg;base64,AAAA' }],
    ['export_request', { type: 'export_request', id: 'x1' }],
    ['ref_options', { type: 'ref_options', id: 'r1', options: [{ kind: 'thread', id: 'sa-0-1a2b', title: 'Fix the build' }] }],
    ['empty ref_options', { type: 'ref_options', id: 'r1', options: [] }],
  ];

  it('keeps only kind, id and title of a ref option', () => {
    const decoded = decodeInbound(
      envelope({ type: 'ref_options', id: 'r1', options: [{ kind: 'session', id: 's1', title: 'This chat', extra: { a: 1 } }] }),
      CHANNEL,
    );
    expect(decoded.ok && decoded.message.type === 'ref_options' ? decoded.message.options : null).toEqual([
      { kind: 'session', id: 's1', title: 'This chat' },
    ]);
  });
  it.each(good)('accepts %s', (_name, body) => {
    expect(drop(envelope(body))).toBe('accepted');
  });

  it('keeps unknown kinds and unknown fields of an accepted document', () => {
    const decoded = decodeInbound(envelope(initBody()), CHANNEL);
    expect(decoded.ok).toBe(true);
    if (decoded.ok && decoded.message.type === 'init') {
      expect(decoded.message.document).toEqual(sampleDocument());
    }
  });

  it('clamps text_scale and ignores unknown colour keys', () => {
    const decoded = decodeInbound(
      envelope({ type: 'theme', theme: { ...lightTheme(), text_scale: 40, colors: { surface: '#fff', glitter: 'red' } } }),
      CHANNEL,
    );
    expect(decoded.ok).toBe(true);
    if (decoded.ok && decoded.message.type === 'theme') {
      expect(decoded.message.theme.text_scale).toBe(3);
      expect(decoded.message.theme.colors).toEqual({ surface: '#fff' });
    }
  });
});

class FakeTransport implements Transport {
  readonly kind = 'none' as const;
  sent: string[] = [];
  receiver: ((text: string) => void) | null = null;
  send(text: string): void {
    this.sent.push(text);
  }
  listen(receiver: (text: string) => void): void {
    this.receiver = receiver;
  }
  close(): void {
    this.receiver = null;
  }
}

describe('Bridge', () => {
  it('sends ready once, with the envelope', () => {
    const transport = new FakeTransport();
    const bridge = new Bridge({ transport, channel: CHANNEL, onMessage: () => {} });
    bridge.sendReady('reactflow', '12.0.0');
    bridge.sendReady('reactflow', '12.0.0');
    expect(transport.sent).toHaveLength(1);
    expect(JSON.parse(transport.sent[0] as string)).toEqual({
      v: 1,
      channel: CHANNEL,
      type: 'ready',
      engine: 'reactflow',
      engine_version: '12.0.0',
    });
  });

  it('delivers valid messages and reports dropped ones', () => {
    const transport = new FakeTransport();
    const onMessage = vi.fn();
    const onDrop = vi.fn();
    new Bridge({ transport, channel: CHANNEL, onMessage, onDrop });
    transport.receiver?.(envelope({ type: 'set_mode', mode: 'read' }));
    transport.receiver?.(envelope({ type: 'set_mode', mode: 'read' }, 'other'));
    expect(onMessage).toHaveBeenCalledTimes(1);
    expect(onDrop).toHaveBeenCalledWith('wrong_channel', expect.any(String));
  });

  it('refuses to send a message over the size limit', () => {
    const transport = new FakeTransport();
    const bridge = new Bridge({ transport, channel: CHANNEL, onMessage: () => {} });
    expect(bridge.send({ type: 'export_result', id: 'a', png_data_url: 'x'.repeat(LIMITS.message_bytes) })).toBe(false);
    expect(transport.sent).toHaveLength(0);
  });
});

describe('transports', () => {
  it('uses the injected host object when it is there', () => {
    const host = { postMessage: vi.fn(), onmessage: null as ((e: { data: unknown }) => void) | null };
    const win = { hermesCanvasHost: host, parent: null, location: { origin: 'https://appassets.androidplatform.net' } };
    const transport = createTransport(win as unknown as Window);
    expect(transport).toBeInstanceOf(HostObjectTransport);
    const got: string[] = [];
    transport.listen((text) => got.push(text));
    transport.send('hello');
    expect(host.postMessage).toHaveBeenCalledWith('hello');
    host.onmessage?.({ data: 'from host' });
    host.onmessage?.({ data: { not: 'a string' } });
    expect(got).toEqual(['from host']);
  });

  it('falls back to the parent frame and only listens to it', () => {
    const listeners: ((e: MessageEvent) => void)[] = [];
    const parent = { postMessage: vi.fn() };
    const win = {
      parent,
      location: { origin: 'http://127.0.0.1:5197' },
      addEventListener: (_type: string, fn: (e: MessageEvent) => void) => listeners.push(fn),
      removeEventListener: () => {},
    };
    const transport = createTransport(win as unknown as Window);
    expect(transport).toBeInstanceOf(ParentFrameTransport);
    const got: string[] = [];
    transport.listen((text) => got.push(text));
    transport.send('hi');
    expect(parent.postMessage).toHaveBeenCalledWith('hi', 'http://127.0.0.1:5197');
    const fire = (source: unknown, origin: string, data: unknown) =>
      listeners.forEach((fn) => fn({ source, origin, data } as unknown as MessageEvent));
    fire(parent, 'http://127.0.0.1:5197', 'ok');
    fire({}, 'http://127.0.0.1:5197', 'from a stranger');
    fire(parent, 'https://evil.example', 'wrong origin');
    fire(parent, 'http://127.0.0.1:5197', { object: true });
    expect(got).toEqual(['ok']);
  });

  it('has no transport when it is neither hosted nor framed', () => {
    const win = { location: { origin: 'null' } } as unknown as Window;
    (win as unknown as { parent: Window }).parent = win;
    expect(createTransport(win).kind).toBe('none');
  });

  it('reads the channel from the query or the fragment', () => {
    expect(readChannel({ search: '?channel=abc-123', hash: '' })).toBe('abc-123');
    expect(readChannel({ search: '?engine=list', hash: '#channel=frag_1' })).toBe('frag_1');
    expect(readChannel({ search: '', hash: '' })).toBeNull();
    expect(readChannel({ search: '?channel=has%20space', hash: '' })).toBeNull();
  });
});

import sampleDocumentJson from '../fixtures/sample-document.json';
import sampleThemeJson from '../fixtures/sample-theme.json';
import { validateInbound as validateInboundForInit } from '../src/bridge/validate';

describe('init without images', () => {
  it('is accepted, since the contract sends images as separate messages', () => {
    const doc = sampleDocumentJson as Record<string, unknown>;
    const result = validateInboundForInit({
      v: 1,
      channel: 'c1',
      type: 'init',
      document: (doc.document ?? doc) as Record<string, unknown>,
      facts: {},
      revision: 1,
      mode: 'edit',
      theme: sampleThemeJson.light as Record<string, unknown>,
    });
    expect(result.ok).toBe(true);
  });
});
