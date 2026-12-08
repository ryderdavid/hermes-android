import { describe, expect, it, vi } from 'vitest';
import {
  Artboard,
  assignPins,
  CAPTION,
  fitTransform,
  GAP,
  layoutFrames,
  MAX_FRAMES,
  visibleFrames,
  zoomAbout,
  type FramePin,
} from '../src/artboard';
import { Bridge, type Host } from '../src/bridge';
import { Overlay } from '../src/overlay';
import { STATES, Studio, type MockState } from '../src/studio';
import { container, fixture } from './helpers';

const ALL_PACKS = ['android-m3e', 'ios-26', 'macos-26', 'web-saas'];

describe('layoutFrames', () => {
  it('puts states across and packs down, captioned above each frame', () => {
    const { frames, width, height } = layoutFrames(['android-m3e', 'ios-26'], STATES, 'compact');
    expect(frames.map((f) => f.key)).toEqual([
      'populated|android-m3e', 'loading|android-m3e', 'empty|android-m3e', 'error|android-m3e',
      'populated|ios-26', 'loading|ios-26', 'empty|ios-26', 'error|ios-26',
    ]);
    expect(frames[1]).toMatchObject({ x: 412 + GAP, y: CAPTION, w: 412, h: 892 });
    expect(frames[4]).toMatchObject({ x: 0, y: CAPTION + 892 + GAP + CAPTION });
    expect(width).toBe(4 * 412 + 3 * GAP);
    expect(height).toBe(2 * (CAPTION + 892) + GAP);
  });

  it('caps the board at 16 frames and drops unknown and repeated packs', () => {
    const { frames } = layoutFrames([...ALL_PACKS, 'windows-11', 'ios-26'], STATES, 'compact');
    expect(frames).toHaveLength(MAX_FRAMES);
    expect(new Set(frames.map((f) => f.pack))).toEqual(new Set(ALL_PACKS));
  });

  it('keeps the usual state order and sizes frames by width class', () => {
    const { frames } = layoutFrames(['web-saas'], ['error', 'populated'] as MockState[], 'expanded');
    expect(frames.map((f) => f.state)).toEqual(['populated', 'error']);
    expect(frames[0]).toMatchObject({ w: 1024, h: 768 });
  });
});

describe('fit and zoom', () => {
  it('fits the whole board in view, centred, never above 100%', () => {
    const t = fitTransform({ width: 1792, height: 1846 }, { width: 900, height: 800 });
    expect(t.scale).toBeCloseTo((800 - 48) / 1846);
    expect(t.x).toBeCloseTo((900 - 1792 * t.scale) / 2);
    expect(fitTransform({ width: 100, height: 100 }, { width: 900, height: 800 }).scale).toBe(1);
  });

  it('zooms about a point, keeping that point still, within limits', () => {
    const t = zoomAbout({ scale: 0.5, x: 10, y: 20 }, 2, 210, 120, 0.1, 2);
    expect(t.scale).toBe(1);
    // The board point under (210, 120) was ((210-10)/0.5, (120-20)/0.5) = (400, 200); it stays there.
    expect(t.x + 400 * t.scale).toBeCloseTo(210);
    expect(t.y + 200 * t.scale).toBeCloseTo(120);
    expect(zoomAbout({ scale: 1.5, x: 0, y: 0 }, 4, 0, 0, 0.1, 2).scale).toBe(2);
  });

  it('builds only frames within the viewport and its margin', () => {
    const { frames } = layoutFrames(ALL_PACKS, STATES, 'compact');
    // Zoomed to 100% on the first frame of a 412 x 892 viewport.
    const near = visibleFrames(frames, { scale: 1, x: 0, y: -CAPTION }, { width: 412, height: 892 });
    expect([...near].sort()).toEqual(['loading|android-m3e', 'loading|ios-26', 'populated|android-m3e', 'populated|ios-26']);
    const all = visibleFrames(frames, fitTransform({ width: 1792, height: 3780 }, { width: 900, height: 800 }), { width: 900, height: 800 });
    expect(all.size).toBe(16);
  });
});

describe('assignPins', () => {
  const { frames } = layoutFrames(['android-m3e', 'ios-26'], STATES, 'compact');
  const statesOf = (mid: string): MockState[] | null =>
    ({ title: [...STATES], row: ['populated', 'loading'], empty_text: ['empty'] } as Record<string, MockState[]>)[mid] ?? null;

  it('draws a pin in its own frame', () => {
    const pins: FramePin[] = [{ n: 1, mid: 'title', status: 'open', frame: { state: 'error', pack: 'ios-26' } }];
    expect([...assignPins(pins, frames, statesOf).keys()]).toEqual(['error|ios-26']);
  });

  it('draws a pin with no frame, or whose frame does not show its part, once in the first frame that does', () => {
    const pins: FramePin[] = [
      { n: 1, mid: 'empty_text', status: 'unsent' },
      { n: 2, mid: 'row', status: 'done', frame: { state: 'error', pack: 'ios-26' } },
      { n: 3, mid: 'title', status: 'open', frame: { state: 'error', pack: 'macos-26' } },
      { n: 4, mid: 'gone', status: 'open' },
    ];
    const map = assignPins(pins, frames, statesOf);
    expect(map.get('empty|android-m3e')?.map((p) => p.n)).toEqual([1]);
    expect(map.get('populated|android-m3e')?.map((p) => p.n)).toEqual([2, 3]);
    expect([...map.values()].flat().some((p) => p.n === 4)).toBe(false);
  });
});

describe('Studio.statesOf', () => {
  it('reads the states a part shows in from data-state, loading derived from populated', () => {
    const studio = new Studio(document, container());
    const { tree, rules } = fixture('coordinator_threads');
    studio.render(tree, rules);
    // This fixture declares its own loading content.
    expect(studio.statesOf('row_2_title')).toEqual(['populated']);
    expect(studio.statesOf('empty_title')).toEqual(['empty']);
    expect(studio.statesOf('title')).toEqual([...STATES]);
    expect(studio.statesOf('nope')).toBeNull();
    studio.render([{ tag: 'ul', attrs: { 'data-mid': 'list', 'data-state': 'populated' }, children: [
      { tag: 'li', attrs: { 'data-mid': 'row' }, children: ['A row'] },
    ] }], []);
    expect(studio.statesOf('row')).toEqual(['populated', 'loading']);
  });
});

const CHANNEL = 'dGVzdC1jaGFubmVsLWlkLTAxMjM0NTY3ODk';

function setup() {
  const sent: Record<string, unknown>[] = [];
  const host: Host = { postMessage: (s) => sent.push(JSON.parse(s)), onmessage: null };
  const studio = new Studio(document, container());
  const overlay = new Overlay(document, studio);
  const bridge = new Bridge(host, CHANNEL, studio, overlay);
  bridge.start();
  const deliver = (m: Record<string, unknown>) => host.onmessage!({ data: JSON.stringify({ v: 1, channel: CHANNEL, ...m }) });
  const { tree, rules } = fixture('coordinator_threads');
  deliver({
    type: 'render', surface_id: 's_1', revision: 3, tree, rules,
    view: { pack: 'android-m3e', state: 'populated', width_class: 'compact', theme: 'light' },
  });
  const artboard = (packs = ['android-m3e', 'ios-26']) =>
    deliver({
      type: 'artboard', surface_id: 's_1', on: true, packs, states: [...STATES],
      labels: { states: { populated: 'Populated', loading: 'Loading', empty: 'Empty', error: 'Error' }, packs: { 'android-m3e': 'Android', 'ios-26': 'iOS' } },
    });
  const board = () => document.querySelector('.artboard') as HTMLElement;
  return { sent, deliver, artboard, board, studio, bridge };
}

describe('Bridge artboard', () => {
  it('shows one frame per state and pack in this page, with captions, and hides the single view', () => {
    const { artboard, board } = setup();
    artboard();
    expect(document.documentElement.hasAttribute('data-artboard')).toBe(true);
    expect(board().hasAttribute('hidden')).toBe(false);
    const cells = Array.from(board().querySelectorAll('.board-cell'));
    expect(cells).toHaveLength(8);
    expect(cells[7]!.querySelector('.board-caption')!.textContent).toBe('Error · iOS');
    expect(document.querySelectorAll('iframe')).toHaveLength(0);
  });

  it('reports the frame with a pick, only in Comment mode', () => {
    const { sent, deliver, artboard, bridge } = setup();
    artboard();
    const frame = bridge.board!.studioOf('empty|ios-26')!;
    const part = frame.find('empty_title')!;
    part.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(sent.some((m) => m.type === 'pick')).toBe(false);
    deliver({ type: 'comment_mode', surface_id: 's_1', on: true });
    part.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(sent.find((m) => m.type === 'pick')).toMatchObject({
      surface_id: 's_1', mid: 'empty_title', frame: { state: 'empty', pack: 'ios-26' },
    });
  });

  it('takes pins with a frame and refuses pins with a bad one', () => {
    const { deliver, artboard, bridge } = setup();
    artboard();
    const board = bridge.board!;
    const spy = vi.spyOn(board, 'setPins');
    deliver({ type: 'pins', surface_id: 's_1', pins: [{ n: 1, mid: 'row_2_title', status: 'open', frame: { state: 'loading', pack: 'ios-26' } }] });
    expect(spy).toHaveBeenLastCalledWith([{ n: 1, mid: 'row_2_title', status: 'open', frame: { state: 'loading', pack: 'ios-26' } }]);
    deliver({ type: 'pins', surface_id: 's_1', pins: [{ n: 1, mid: 'row_2_title', status: 'open', frame: { state: 'loading', pack: 'windows' } }] });
    expect(spy).toHaveBeenCalledTimes(1);
  });

  it('draws a new revision in the frames it has built, and keeps the single view parts', () => {
    const { sent, deliver, artboard, bridge } = setup();
    artboard();
    const before = bridge.board!.studioOf('populated|android-m3e');
    const { tree, rules } = fixture('astro_sequencer_hud');
    deliver({ type: 'render', surface_id: 's_1', revision: 4, tree, rules, view: { pack: 'android-m3e', state: 'populated', width_class: 'compact', theme: 'light' } });
    const after = bridge.board!.studioOf('populated|android-m3e');
    expect(after).not.toBe(before);
    expect(after).not.toBeNull();
    expect((sent.filter((m) => m.type === 'rendered').at(-1)!.parts as unknown[]).length).toBeGreaterThan(0);
  });

  it('turns off back to the single view', () => {
    const { deliver, artboard, board } = setup();
    artboard();
    deliver({ type: 'artboard', surface_id: 's_1', on: false });
    expect(document.documentElement.hasAttribute('data-artboard')).toBe(false);
    expect(board().hasAttribute('hidden')).toBe(true);
  });

  it('ignores an artboard message for another surface', () => {
    const { deliver, board } = setup();
    deliver({ type: 'artboard', surface_id: 's_other', on: true, packs: ['android-m3e'] });
    expect(board()).toBeNull();
  });
});

function boardWith(packs = ['android-m3e', 'ios-26']) {
  document.body.replaceChildren();
  const clicks: { frame: string; mid: string | null }[] = [];
  const single = new Studio(document, container());
  const { tree, rules } = fixture('coordinator_threads');
  single.render(tree, rules);
  const ab = new Artboard(
    document,
    (event, frame, studio) => clicks.push({ frame: `${frame.state}|${frame.pack}`, mid: studio.partAt(event.target)?.getAttribute('data-mid') ?? null }),
    (mid) => single.statesOf(mid),
  );
  ab.setFrames(packs, STATES, { states: {}, packs: {} });
  ab.show(true);
  ab.render(tree, rules);
  return { ab, clicks };
}

function pointer(type: string, id: number, x: number, y: number, timeStamp = 0): PointerEvent {
  const e = new MouseEvent(type, { bubbles: true, cancelable: true, clientX: x, clientY: y, composed: true }) as unknown as PointerEvent;
  Object.defineProperty(e, 'pointerId', { value: id });
  Object.defineProperty(e, 'timeStamp', { value: timeStamp });
  return e;
}

describe('Artboard', () => {
  it('builds only the frames near the viewport when zoomed in, and the rest when panned near', () => {
    const { ab } = boardWith(ALL_PACKS);
    expect(ab.built).toHaveLength(16);
    ab.setTransform({ scale: 1, x: 0, y: -CAPTION });
    ab.render(fixture('coordinator_threads').tree, fixture('coordinator_threads').rules);
    // jsdom: 1024 x 768 viewport, margin half of it.
    // The first two rows are in view or its margin; macOS and Web are not.
    expect(ab.built.sort()).toEqual(layoutFrames(['android-m3e', 'ios-26'], STATES, 'compact').frames.map((f) => f.key).sort());
    ab.setTransform({ scale: 1, x: -3 * (412 + GAP), y: -3 * (892 + GAP + CAPTION) });
    ab.refresh();
    expect(ab.built).toContain('error|web-saas');
  });

  it('pans with one pointer and pinches with two, and a drag is not a tap', () => {
    const { ab } = boardWith();
    const el = ab.element;
    const t0 = ab.transform;
    el.dispatchEvent(pointer('pointerdown', 1, 100, 100));
    el.dispatchEvent(pointer('pointermove', 1, 104, 103));
    expect(ab.transform).toEqual(t0); // inside the tap slop
    el.dispatchEvent(pointer('pointermove', 1, 160, 130));
    expect(ab.transform.x).toBeCloseTo(t0.x + 60);
    expect(ab.transform.y).toBeCloseTo(t0.y + 30);
    el.dispatchEvent(pointer('pointerup', 1, 160, 130));
    const click = new MouseEvent('click', { bubbles: true, cancelable: true });
    el.dispatchEvent(click);
    expect(click.defaultPrevented).toBe(true);

    const t1 = ab.transform;
    el.dispatchEvent(pointer('pointerdown', 1, 400, 300));
    el.dispatchEvent(pointer('pointerdown', 2, 500, 300));
    el.dispatchEvent(pointer('pointermove', 2, 600, 300));
    expect(ab.transform.scale).toBeCloseTo(t1.scale * 2);
    el.dispatchEvent(pointer('pointerup', 2, 600, 300));
    el.dispatchEvent(pointer('pointerup', 1, 400, 300));
  });

  it('zooms to 100% on a double-tap and back to fit on the next', () => {
    const { ab } = boardWith();
    const fit = ab.transform.scale;
    expect(fit).toBeLessThan(1);
    const tap = (t: number) => {
      ab.element.dispatchEvent(pointer('pointerdown', 1, 300, 200, t));
      ab.element.dispatchEvent(pointer('pointerup', 1, 300, 200, t + 50));
    };
    tap(1000);
    tap(1200);
    expect(ab.transform.scale).toBe(1);
    tap(3000);
    tap(3200);
    expect(ab.transform.scale).toBeCloseTo(fit);
  });

  it('passes a click in a frame to its handler with that frame, unless it ended a drag', () => {
    const { ab, clicks } = boardWith();
    const part = ab.studioOf('error|ios-26')!.find('title')!;
    part.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(clicks).toEqual([{ frame: 'error|ios-26', mid: 'title' }]);
    ab.element.dispatchEvent(pointer('pointerdown', 1, 100, 100));
    ab.element.dispatchEvent(pointer('pointermove', 1, 180, 100));
    ab.element.dispatchEvent(pointer('pointerup', 1, 180, 100));
    part.dispatchEvent(new MouseEvent('click', { bubbles: true, composed: true }));
    expect(clicks).toHaveLength(1);
  });
});
