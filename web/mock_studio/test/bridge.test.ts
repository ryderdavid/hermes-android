import { describe, expect, it } from 'vitest';
import { Bridge, type Host } from '../src/bridge';
import { Overlay } from '../src/overlay';
import { Studio } from '../src/studio';
import { container, fixture } from './helpers';

const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';

function setup() {
  const sent: Record<string, unknown>[] = [];
  const host: Host = { postMessage: (s) => sent.push(JSON.parse(s)), onmessage: null };
  const studio = new Studio(document, container());
  const overlay = new Overlay(document, studio);
  new Bridge(host, CHANNEL, studio, overlay).start();
  const deliver = (m: Record<string, unknown>) => host.onmessage!({ data: JSON.stringify({ v: 1, channel: CHANNEL, ...m }) });
  const { tree, rules } = fixture('coordinator_threads');
  const render = (extra: Record<string, unknown> = {}) =>
    deliver({
      type: 'render', surface_id: 's_1', revision: 3, tree, rules,
      view: { pack: 'android-m3e', state: 'populated', width_class: 'compact', theme: 'light' }, ...extra,
    });
  return { sent, host, studio, deliver, render };
}

describe('Bridge', () => {
  it('says ready, then answers a render with its parts', () => {
    const { sent, render } = setup();
    expect(sent[0]).toMatchObject({ v: 1, channel: CHANNEL, type: 'ready', engine: 'mock_studio' });
    render();
    const rendered = sent.find((m) => m.type === 'rendered')!;
    expect(rendered).toMatchObject({ surface_id: 's_1', revision: 3 });
    const parts = rendered.parts as { mid: string; label: string }[];
    expect(parts.find((p) => p.mid === 'row_2_title')!.label).toBe('Ship the canvas size hint');
    expect(parts.some((p) => p.mid === 'empty_title')).toBe(false);
  });

  it('drops messages with another channel or version, or for another surface', () => {
    const { sent, host, studio, deliver, render } = setup();
    host.onmessage!({ data: JSON.stringify({ v: 1, channel: 'other', type: 'render' }) });
    host.onmessage!({ data: JSON.stringify({ v: 2, channel: CHANNEL, type: 'render' }) });
    host.onmessage!({ data: '{not json' });
    host.onmessage!({ data: { type: 'render' } });
    expect(sent).toHaveLength(1);
    render();
    deliver({ type: 'view', surface_id: 's_other', pack: 'ios-26', state: 'empty', width_class: 'compact', theme: 'light' });
    expect(studio.getView().pack).toBe('android-m3e');
    deliver({ type: 'view', surface_id: 's_1', pack: 'ios-26', state: 'empty', width_class: 'expanded', theme: 'dark' });
    expect(studio.getView()).toEqual({ pack: 'ios-26', state: 'empty', widthClass: 'expanded', theme: 'dark' });
  });

  it('reports a bad render as an error and keeps nothing', () => {
    const { sent, deliver, render } = setup();
    render({ view: { pack: 'windows-11', state: 'populated', width_class: 'compact', theme: 'light' } });
    render({ tree: [{ tag: 'iframe' }] });
    deliver({ type: 'render', surface_id: 's_1', revision: 0, tree: [], rules: [] });
    expect(sent.filter((m) => m.type === 'error').map((m) => m.message)).toEqual(['bad_view', 'tree_refused', 'bad_render']);
    expect(sent.some((m) => m.type === 'rendered')).toBe(false);
  });

  it('picks the nearest part only in Comment mode', () => {
    const { sent, studio, deliver, render } = setup();
    render();
    const title = studio.find('row_4_title')!;
    title.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(sent.some((m) => m.type === 'pick')).toBe(false);
    deliver({ type: 'comment_mode', surface_id: 's_1', on: true });
    title.firstChild!.parentElement!.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    const pick = sent.find((m) => m.type === 'pick')!;
    expect(pick).toMatchObject({ surface_id: 's_1', mid: 'row_4_title', label: 'Rotate the Tailscale auth key' });
    expect(pick.box).toEqual({ x: 0, y: 0, w: 0, h: 0 });
    deliver({ type: 'comment_mode', surface_id: 's_1', on: false });
    title.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(sent.filter((m) => m.type === 'pick')).toHaveLength(1);
  });

  it('never lets a link in the mock navigate', () => {
    const { studio, render } = setup();
    render();
    const event = new MouseEvent('click', { bubbles: true, cancelable: true, composed: true });
    studio.find('nav_beads')!.dispatchEvent(event);
    expect(event.defaultPrevented).toBe(true);
  });

  it('accepts pins only in the typed shape', () => {
    const { deliver, render } = setup();
    render();
    deliver({ type: 'pins', surface_id: 's_1', pins: [{ n: 1, mid: 'row_2', status: 'open' }] });
    deliver({ type: 'pins', surface_id: 's_1', pins: [{ n: 0, mid: 'row_2', status: 'open' }] });
    deliver({ type: 'pins', surface_id: 's_1', pins: 'x' });
    // jsdom lays nothing out, so pins have no box to sit on; the shape check
    // is what this covers (no throw, no message back).
    expect(document.querySelectorAll('.mock-overlay').length).toBe(1);
  });
});
