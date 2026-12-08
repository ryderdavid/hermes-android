// The artboard (design MS8b): the mock as frames, one per state and target
// pack, on one zoomable, pannable board in this one page. Each frame is its
// own Studio (a closed shadow root built by the same renderer); frames out
// of view are not built. Pins and the outline are drawn per frame, outside
// the shadow roots, at a fixed screen size.
import type { Pin } from './overlay';
import { FRAME_HEIGHT_PX, PACKS, STATES, Studio, WIDTH_PX, type MockState, type Theme, type WidthClass } from './studio';

export const MAX_FRAMES = 16;
/** Board pixels between frames, above each frame for its caption, and around the board when fitted. */
export const GAP = 48;
export const CAPTION = 32;
export const MARGIN = 24;
/** Zoom runs from half the fit scale to this. */
export const MAX_SCALE = 2;
/** How far a pointer may move and still be a tap; how close two taps make a double-tap. */
const TAP_SLOP = 8;
const DOUBLE_TAP_MS = 300;
const DOUBLE_TAP_SLOP = 24;

export type Frame = { state: MockState; pack: string };
export type FramePin = Pin & { frame?: Frame };
export type Labels = { states: Record<string, string>; packs: Record<string, string> };
export type Placed = Frame & { key: string; x: number; y: number; w: number; h: number };
export type Transform = { scale: number; x: number; y: number };
export type Size = { width: number; height: number };

export const frameKey = (f: Frame): string => `${f.state}|${f.pack}`;

export function isFrame(value: unknown): value is Frame {
  if (!value || typeof value !== 'object') return false;
  const { state, pack } = value as Record<string, unknown>;
  return STATES.includes(state as MockState) && typeof pack === 'string' && pack in PACKS;
}

/**
 * Places the frames: states across in their usual order, packs down in the
 * order given, at most [MAX_FRAMES]. [x], [y] are the mock's top left in
 * board pixels (its caption sits above it).
 */
export function layoutFrames(packs: string[], states: readonly MockState[], widthClass: WidthClass): { frames: Placed[] } & Size {
  const rows = [...new Set(packs.filter((p) => p in PACKS))].slice(0, 4);
  const cols = STATES.filter((s) => states.includes(s));
  const w = WIDTH_PX[widthClass];
  const h = FRAME_HEIGHT_PX[widthClass];
  const frames: Placed[] = [];
  rows.forEach((pack, r) =>
    cols.forEach((state, c) => {
      if (frames.length < MAX_FRAMES) {
        frames.push({ state, pack, key: frameKey({ state, pack }), x: c * (w + GAP), y: r * (CAPTION + h + GAP) + CAPTION, w, h });
      }
    }),
  );
  const width = cols.length ? cols.length * (w + GAP) - GAP : 0;
  const height = rows.length ? rows.length * (CAPTION + h + GAP) - GAP : 0;
  return { frames, width, height };
}

/** The transform that shows the whole board in [viewport], centred, never above 100%. */
export function fitTransform(board: Size, viewport: Size): Transform {
  if (board.width <= 0 || board.height <= 0 || viewport.width <= 0 || viewport.height <= 0) return { scale: 1, x: 0, y: 0 };
  const scale = Math.min(1, (viewport.width - 2 * MARGIN) / board.width, (viewport.height - 2 * MARGIN) / board.height);
  const s = Math.max(scale, 0.01);
  return { scale: s, x: (viewport.width - board.width * s) / 2, y: (viewport.height - board.height * s) / 2 };
}

/** [t] scaled by [factor] about the screen point ([px], [py]), the scale kept within [min]..[max]. */
export function zoomAbout(t: Transform, factor: number, px: number, py: number, min: number, max: number): Transform {
  const scale = Math.min(max, Math.max(min, t.scale * factor));
  const k = scale / t.scale;
  return { scale, x: px - (px - t.x) * k, y: py - (py - t.y) * k };
}

/** The frames whose screen box meets the viewport grown by [margin] of its size on each side. */
export function visibleFrames(frames: Placed[], t: Transform, viewport: Size, margin = 0.5): Set<string> {
  const mx = viewport.width * margin;
  const my = viewport.height * margin;
  const out = new Set<string>();
  for (const f of frames) {
    const left = t.x + f.x * t.scale;
    const top = t.y + (f.y - CAPTION) * t.scale;
    const right = left + f.w * t.scale;
    const bottom = top + (f.h + CAPTION) * t.scale;
    if (right >= -mx && left <= viewport.width + mx && bottom >= -my && top <= viewport.height + my) out.add(f.key);
  }
  return out;
}

/**
 * The frame each pin is drawn in: its own frame when that is on the board
 * and shows its part, else the first frame (in board order) that shows the
 * part. [statesOf] gives the states a part shows in, `null` when it is gone.
 */
export function assignPins(pins: FramePin[], frames: Placed[], statesOf: (mid: string) => MockState[] | null): Map<string, FramePin[]> {
  const out = new Map<string, FramePin[]>();
  for (const pin of pins) {
    const states = statesOf(pin.mid);
    if (!states) continue;
    const own = pin.frame ? frames.find((f) => f.key === frameKey(pin.frame!)) : undefined;
    const target = own && states.includes(own.state) ? own : frames.find((f) => states.includes(f.state));
    if (!target) continue;
    const list = out.get(target.key) ?? [];
    list.push(pin);
    out.set(target.key, list);
  }
  return out;
}

type Cell = { placed: Placed; root: HTMLElement; mock: HTMLElement; overlay: HTMLElement; studio: Studio | null };

export type FrameClick = (event: MouseEvent, frame: Frame, studio: Studio) => void;

export class Artboard {
  readonly element: HTMLElement;
  private readonly board: HTMLElement;
  private cells: Cell[] = [];
  private size: Size = { width: 0, height: 0 };
  private t: Transform = { scale: 1, x: 0, y: 0 };
  /** The owner zoomed or panned: a resize keeps the transform instead of fitting again. */
  private moved = false;
  private packs: string[] = [];
  private states: MockState[] = [...STATES];
  private labels: Labels = { states: {}, packs: {} };
  private widthClass: WidthClass = 'compact';
  private theme: Theme = 'light';
  private tree: unknown = null;
  private rules: unknown = [];
  private pins: FramePin[] = [];
  private selected: { mid: string; frame: Frame } | null = null;
  private commentMode = false;
  private pending = 0;
  private readonly pointers = new Map<number, { x: number; y: number }>();
  private gesture: { t: Transform; x: number; y: number; dist: number } | null = null;
  private dragged = false;
  private lastTap: { time: number; x: number; y: number } | null = null;

  constructor(
    private readonly doc: Document,
    private readonly onFrameClick: FrameClick,
    private readonly statesOf: (mid: string) => MockState[] | null,
    private readonly packBase = 'packs/',
  ) {
    this.element = doc.createElement('div');
    this.element.className = 'artboard';
    this.element.setAttribute('hidden', '');
    this.board = doc.createElement('div');
    this.board.className = 'board';
    this.element.appendChild(this.board);
    doc.body.appendChild(this.element);
    this.listen();
  }

  get transform(): Transform {
    return { ...this.t };
  }

  /** The frames on the board, and which of them are built now. */
  get frames(): Placed[] {
    return this.cells.map((c) => c.placed);
  }

  get built(): string[] {
    return this.cells.filter((c) => c.studio).map((c) => c.placed.key);
  }

  /** The Studio drawing frame [key], when built. */
  studioOf(key: string): Studio | null {
    return this.cells.find((c) => c.placed.key === key)?.studio ?? null;
  }

  show(on: boolean): void {
    this.element.toggleAttribute('hidden', !on);
    if (on) this.layout();
  }

  get shown(): boolean {
    return !this.element.hasAttribute('hidden');
  }

  setFrames(packs: string[], states: readonly MockState[], labels: Labels): void {
    const same = packs.join() === this.packs.join() && states.join() === this.states.join();
    this.labels = labels;
    this.packs = [...packs];
    this.states = [...states];
    if (same && this.cells.length) {
      for (const cell of this.cells) this.caption(cell);
      return;
    }
    this.rebuild();
  }

  setView(widthClass: WidthClass, theme: Theme): void {
    if (widthClass !== this.widthClass) {
      this.widthClass = widthClass;
      this.theme = theme;
      this.rebuild();
      return;
    }
    if (theme === this.theme) return;
    this.theme = theme;
    for (const cell of this.cells) cell.studio?.setView(this.viewOf(cell.placed));
  }

  setCommentMode(on: boolean): void {
    this.commentMode = on;
    if (!on) this.select(null);
  }

  /** A new revision: every frame is emptied and the ones in view are drawn again. */
  render(tree: unknown, rules: unknown): void {
    this.tree = tree;
    this.rules = rules;
    for (const cell of this.cells) this.empty(cell);
    this.refresh();
  }

  setPins(pins: FramePin[]): void {
    this.pins = pins;
    this.drawOverlays();
  }

  select(mid: string | null, frame?: Frame): void {
    this.selected = mid && frame ? { mid, frame } : null;
    this.drawOverlays();
  }

  /** The viewport changed size: fit again unless the owner has moved the board. */
  layout(): void {
    if (!this.moved) this.t = fitTransform(this.size, this.viewport());
    this.apply();
  }

  /** Fits the whole board in view. */
  fit(): void {
    this.moved = false;
    this.layout();
  }

  setTransform(t: Transform): void {
    this.moved = true;
    this.t = this.clamp(t);
    this.apply();
  }

  /** Builds the frames now in view (and a margin around it); drawn once their pack has loaded. */
  refresh(): void {
    if (!this.shown || this.tree === null) return;
    const visible = visibleFrames(this.frames, this.t, this.viewport());
    for (const cell of this.cells) {
      if (cell.studio || !visible.has(cell.placed.key)) continue;
      this.build(cell);
    }
  }

  private viewport(): Size {
    const win = this.doc.defaultView;
    return { width: this.element.clientWidth || win?.innerWidth || 0, height: this.element.clientHeight || win?.innerHeight || 0 };
  }

  private viewOf(f: Frame) {
    return { pack: f.pack, state: f.state, widthClass: this.widthClass, theme: this.theme };
  }

  private rebuild(): void {
    this.board.replaceChildren();
    const { frames, width, height } = layoutFrames(this.packs, this.states, this.widthClass);
    this.size = { width, height };
    this.board.style.setProperty('width', `${width}px`);
    this.board.style.setProperty('height', `${height}px`);
    this.cells = frames.map((placed) => {
      const root = this.doc.createElement('div');
      root.className = 'board-cell';
      root.setAttribute('data-frame', placed.key);
      this.place(root, placed.x, placed.y - CAPTION, placed.w, placed.h + CAPTION);
      // The caption sits on the frame's top edge and grows upward into the gap.
      const caption = this.doc.createElement('div');
      caption.className = 'board-caption';
      caption.style.setProperty('bottom', `${placed.h}px`);
      const mock = this.doc.createElement('div');
      mock.className = 'board-mock';
      this.place(mock, 0, CAPTION, placed.w, placed.h);
      const overlay = this.doc.createElement('div');
      overlay.className = 'board-overlay';
      this.place(overlay, 0, CAPTION, placed.w, placed.h);
      root.append(caption, mock, overlay);
      this.board.appendChild(root);
      const cell = { placed, root, mock, overlay, studio: null };
      this.caption(cell);
      return cell;
    });
    this.moved = false;
    this.layout();
  }

  private caption(cell: Cell): void {
    const caption = cell.root.querySelector('.board-caption');
    const { state, pack } = cell.placed;
    if (caption) caption.textContent = `${this.labels.states[state] ?? state} · ${this.labels.packs[pack] ?? pack}`;
  }

  private build(cell: Cell): void {
    const host = this.doc.createElement('div');
    host.className = 'board-studio';
    cell.mock.appendChild(host);
    const studio = new Studio(this.doc, host, this.packBase, true);
    try {
      studio.render(this.tree, this.rules);
    } catch {
      host.remove();
      return;
    }
    studio.setView(this.viewOf(cell.placed));
    studio.onClick((event) => this.onFrameClick(event, cell.placed, studio));
    cell.studio = studio;
    cell.root.setAttribute('data-built', '');
    void studio.packLoaded().then(() => {
      if (cell.studio === studio) this.drawOverlay(cell);
    });
  }

  private empty(cell: Cell): void {
    cell.studio = null;
    cell.root.removeAttribute('data-built');
    for (const host of Array.from(cell.mock.querySelectorAll('.board-studio'))) host.remove();
    cell.overlay.replaceChildren();
  }

  private drawOverlays(): void {
    for (const cell of this.cells) this.drawOverlay(cell);
  }

  private drawOverlay(cell: Cell): void {
    cell.overlay.replaceChildren();
    const studio = cell.studio;
    if (!studio) return;
    const origin = cell.mock.getBoundingClientRect();
    const local = (element: Element) => {
      const r = element.getBoundingClientRect();
      const s = this.t.scale;
      return { x: (r.left - origin.left) / s, y: (r.top - origin.top) / s, w: r.width / s, h: r.height / s };
    };
    const sel = this.selected;
    if (sel && frameKey(sel.frame) === cell.placed.key) {
      const part = studio.find(sel.mid);
      const box = part ? local(part) : null;
      if (box && (box.w > 0 || box.h > 0)) {
        const outline = this.doc.createElement('div');
        outline.className = 'mock-outline';
        this.place(outline, box.x - 2, box.y - 2, box.w + 4, box.h + 4);
        cell.overlay.appendChild(outline);
      }
    }
    const mine = assignPins(this.pins, this.frames, this.statesOf).get(cell.placed.key) ?? [];
    for (const pin of mine) {
      const part = studio.find(pin.mid);
      const box = part ? local(part) : null;
      if (!box || (box.w <= 0 && box.h <= 0)) continue;
      const disc = this.doc.createElement('div');
      disc.className = 'mock-pin';
      disc.setAttribute('data-status', pin.status);
      disc.textContent = String(pin.n);
      // On the part's top right corner, kept inside the frame at its screen size.
      const r = 12 / this.t.scale;
      const cx = Math.min(Math.max(box.x + box.w, r), cell.placed.w - r);
      const cy = Math.min(Math.max(box.y, r), cell.placed.h - r);
      this.place(disc, cx - 12, cy - 12, 24, 24);
      cell.overlay.appendChild(disc);
    }
  }

  private clamp(t: Transform): Transform {
    const min = fitTransform(this.size, this.viewport()).scale / 2;
    if (t.scale >= min && t.scale <= MAX_SCALE) return t;
    const scale = Math.min(MAX_SCALE, Math.max(min, t.scale));
    return { ...t, scale };
  }

  private apply(): void {
    const { scale, x, y } = this.t;
    this.board.style.setProperty('transform', `translate(${x}px, ${y}px) scale(${scale})`);
    // Pins and the outline keep their screen size; captions grow up to 2.5x to stay readable.
    this.board.style.setProperty('--board-inv', (1 / scale).toFixed(4));
    this.board.style.setProperty('--board-cap', Math.min(1 / scale, 2.5).toFixed(4));
    this.scheduleRefresh();
  }

  private scheduleRefresh(): void {
    const win = this.doc.defaultView;
    if (!win?.requestAnimationFrame) return this.refresh();
    if (this.pending) return;
    this.pending = win.requestAnimationFrame(() => {
      this.pending = 0;
      this.refresh();
    });
  }

  private place(element: HTMLElement, x: number, y: number, w: number, h: number): void {
    element.style.setProperty('left', `${Math.round(x)}px`);
    element.style.setProperty('top', `${Math.round(y)}px`);
    element.style.setProperty('width', `${Math.round(w)}px`);
    element.style.setProperty('height', `${Math.round(h)}px`);
  }

  // ── Gestures: pan, pinch, wheel, double-tap ─────────────────────────

  private listen(): void {
    const el = this.element;
    el.addEventListener('pointerdown', (e) => this.down(e));
    el.addEventListener('pointermove', (e) => this.move(e));
    el.addEventListener('pointerup', (e) => this.up(e));
    el.addEventListener('pointercancel', (e) => this.up(e, true));
    el.addEventListener('wheel', (e) => this.wheel(e), { passive: false });
    // A drag or a pinch is never a tap: its click goes nowhere.
    el.addEventListener(
      'click',
      (e) => {
        if (!this.dragged) return;
        e.preventDefault();
        e.stopPropagation();
      },
      true,
    );
  }

  private startGesture(): void {
    const points = [...this.pointers.values()];
    const [a, b] = points;
    if (!a) {
      this.gesture = null;
      return;
    }
    const mx = b ? (a.x + b.x) / 2 : a.x;
    const my = b ? (a.y + b.y) / 2 : a.y;
    this.gesture = { t: { ...this.t }, x: mx, y: my, dist: b ? Math.hypot(a.x - b.x, a.y - b.y) : 0 };
  }

  down(e: PointerEvent): void {
    if (this.pointers.size === 0) this.dragged = false;
    if (this.pointers.size >= 2) return;
    this.pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
    if (this.pointers.size === 2) this.dragged = true;
    this.startGesture();
  }

  move(e: PointerEvent): void {
    if (!this.pointers.has(e.pointerId) || !this.gesture) return;
    this.pointers.set(e.pointerId, { x: e.clientX, y: e.clientY });
    const g = this.gesture;
    const [a, b] = [...this.pointers.values()];
    if (!a) return;
    if (b) {
      const mx = (a.x + b.x) / 2;
      const my = (a.y + b.y) / 2;
      const factor = g.dist > 0 ? Math.hypot(a.x - b.x, a.y - b.y) / g.dist : 1;
      const zoomed = zoomAbout(g.t, factor, g.x, g.y, 0, Infinity);
      this.setTransform({ ...zoomed, x: zoomed.x + mx - g.x, y: zoomed.y + my - g.y });
      return;
    }
    const dx = a.x - g.x;
    const dy = a.y - g.y;
    if (!this.dragged && Math.hypot(dx, dy) <= TAP_SLOP) return;
    this.dragged = true;
    this.setTransform({ ...g.t, x: g.t.x + dx, y: g.t.y + dy });
  }

  up(e: PointerEvent, cancel = false): void {
    if (!this.pointers.delete(e.pointerId)) return;
    if (this.pointers.size > 0) {
      // A pinch became a pan: carry on from where the board is.
      this.startGesture();
      return;
    }
    this.gesture = null;
    if (cancel || this.dragged) return;
    const now = e.timeStamp || Date.now();
    const last = this.lastTap;
    if (last && now - last.time <= DOUBLE_TAP_MS && Math.hypot(e.clientX - last.x, e.clientY - last.y) <= DOUBLE_TAP_SLOP) {
      this.lastTap = null;
      // In Comment mode a tap on a frame picks a part; only the board around the frames zooms.
      const onMock = (e.target as Element | null)?.closest?.('.board-mock');
      if (!this.commentMode || !onMock) this.doubleTap(e.clientX, e.clientY);
      return;
    }
    this.lastTap = { time: now, x: e.clientX, y: e.clientY };
  }

  /** Zooms to 100% at the point, or from 100% or closer back to fit. */
  doubleTap(x: number, y: number): void {
    if (this.t.scale < 0.999) this.setTransform(zoomAbout(this.t, 1 / this.t.scale, x, y, 0, MAX_SCALE));
    else this.fit();
  }

  wheel(e: WheelEvent): void {
    e.preventDefault();
    if (e.ctrlKey) this.setTransform(zoomAbout(this.t, Math.exp(-e.deltaY / 100), e.clientX, e.clientY, 0, Infinity));
    else this.setTransform({ ...this.t, x: this.t.x - e.deltaX, y: this.t.y - e.deltaY });
  }
}
