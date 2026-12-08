// The typed bridge between the live Studio page and the app (CONTRACT.md).
// The host object is the trusted host's origin-scoped WebMessageListener:
// postMessage(string) to send, onmessage to receive. Every message carries
// v 1 and this page's channel; anything else is dropped.
import { Artboard, isFrame, type Frame, type FramePin, type Labels } from './artboard';
import { Overlay } from './overlay';
import { isView, labelOf, STATES, Studio, TreeRefused, type MockState, type Theme, type WidthClass } from './studio';

export const ENGINE = 'mock_studio';
export const ENGINE_VERSION = '1';
export const HOST_OBJECT_NAME = 'hermesCanvasHost';
const MAX_PINS = 200;

export type Host = { postMessage(message: string): void; onmessage: ((event: { data: unknown }) => void) | null };

type Inbound = Record<string, unknown> & { type: string };

function viewFrom(m: Record<string, unknown>): unknown {
  return { pack: m.pack, state: m.state as MockState, widthClass: m.width_class as WidthClass, theme: m.theme as Theme };
}

function pinsFrom(value: unknown): FramePin[] | null {
  if (!Array.isArray(value) || value.length > MAX_PINS) return null;
  const pins: FramePin[] = [];
  for (const p of value) {
    if (!p || typeof p !== 'object') return null;
    const { n, mid, status, frame } = p as Record<string, unknown>;
    if (!Number.isInteger(n) || (n as number) < 1 || typeof mid !== 'string') return null;
    if (status !== 'unsent' && status !== 'open' && status !== 'done') return null;
    if (frame !== undefined && frame !== null && !isFrame(frame)) return null;
    pins.push({ n: n as number, mid, status, ...(frame ? { frame: { state: frame.state, pack: frame.pack } } : {}) });
  }
  return pins;
}

/** Short display strings by key, as the app sends them (the page has no strings of its own). */
function stringsFrom(value: unknown, keys: readonly string[]): Record<string, string> {
  const out: Record<string, string> = {};
  if (!value || typeof value !== 'object') return out;
  for (const key of keys) {
    const v = (value as Record<string, unknown>)[key];
    if (typeof v === 'string' && v.length <= 64) out[key] = v;
  }
  return out;
}

export class Bridge {
  private surfaceId: string | null = null;
  private revision = 0;
  private commentMode = false;
  private artboard: Artboard | null = null;

  constructor(
    private readonly host: Host,
    private readonly channel: string,
    private readonly studio: Studio,
    private readonly overlay: Overlay,
  ) {}

  start(): void {
    this.host.onmessage = (event) => this.receive(event.data);
    this.studio.onClick((event) => this.onClick(event));
    this.send('ready', { engine: ENGINE, engine_version: ENGINE_VERSION });
  }

  send(type: string, fields: Record<string, unknown> = {}): void {
    try {
      this.host.postMessage(JSON.stringify({ ...fields, v: 1, channel: this.channel, type }));
    } catch {
      // The host went away; nothing to tell.
    }
  }

  receive(data: unknown): void {
    if (typeof data !== 'string' || data.length > 524288) return;
    let m: Inbound;
    try {
      m = JSON.parse(data) as Inbound;
    } catch {
      return;
    }
    if (!m || typeof m !== 'object' || m.v !== 1 || m.channel !== this.channel || typeof m.type !== 'string') return;
    if (m.type === 'render') return this.render(m);
    // Everything else is about the mock already drawn, and only that one.
    if (this.surfaceId === null || m.surface_id !== this.surfaceId) return;
    switch (m.type) {
      case 'view': {
        const view = viewFrom(m);
        if (!isView(view as never)) return this.error('bad_view');
        this.studio.setView(view as never);
        this.artboard?.setView((view as { widthClass: WidthClass }).widthClass, (view as { theme: Theme }).theme);
        void this.studio.packLoaded().then(() => this.overlay.layout());
        return this.rendered();
      }
      case 'comment_mode':
        this.commentMode = m.on === true;
        this.artboard?.setCommentMode(this.commentMode);
        if (!this.commentMode) this.overlay.select(null);
        return;
      case 'select': {
        const mid = typeof m.mid === 'string' ? m.mid : null;
        if (isFrame(m.frame) && this.artboard?.shown) this.artboard.select(mid, m.frame);
        else this.overlay.select(mid);
        return;
      }
      case 'pins': {
        const pins = pinsFrom(m.pins);
        if (!pins) return;
        this.overlay.setPins(pins);
        this.artboard?.setPins(pins);
        return;
      }
      case 'artboard':
        return this.setArtboard(m);
    }
  }

  /** Turns the artboard on or off, with its packs, states and captions (design MS8b). */
  private setArtboard(m: Inbound): void {
    const on = m.on === true;
    const doc = this.studio.frame.ownerDocument;
    if (on && !this.artboard) {
      this.artboard = new Artboard(
        doc,
        (event, frame, studio) => this.onClick(event, studio, frame),
        (mid) => this.studio.statesOf(mid),
      );
      this.artboard.setCommentMode(this.commentMode);
    }
    const artboard = this.artboard;
    if (!artboard) return;
    if (on) {
      const packs = Array.isArray(m.packs) ? m.packs.filter((p): p is string => typeof p === 'string') : [];
      const states = Array.isArray(m.states) ? STATES.filter((s) => (m.states as unknown[]).includes(s)) : [...STATES];
      const labels = (m.labels ?? {}) as Record<string, unknown>;
      const strings: Labels = { states: stringsFrom(labels.states, STATES), packs: stringsFrom(labels.packs, packs) };
      const view = this.studio.getView();
      artboard.setView(view.widthClass, view.theme);
      artboard.setFrames(packs, states, strings);
      artboard.setCommentMode(this.commentMode);
    }
    doc.documentElement.toggleAttribute('data-artboard', on);
    artboard.show(on);
    if (on) artboard.render(this.drawn.tree, this.drawn.rules);
    else this.overlay.layout();
  }

  /** The artboard, once it has been turned on. */
  get board(): Artboard | null {
    return this.artboard;
  }

  /** The tree and rules last drawn, for the artboard's frames. */
  private drawn: { tree: unknown; rules: unknown } = { tree: null, rules: [] };

  /** The viewport changed size. */
  resize(): void {
    this.studio.fit();
    this.overlay.layout();
    if (this.artboard?.shown) this.artboard.layout();
  }

  private render(m: Inbound): void {
    const surface = m.surface_id;
    const revision = m.revision;
    const view = viewFrom((m.view ?? {}) as Record<string, unknown>);
    if (typeof surface !== 'string' || !surface || surface.length > 128) return this.error('bad_render');
    if (!Number.isInteger(revision) || (revision as number) < 1) return this.error('bad_render');
    if (!isView(view as never)) return this.error('bad_view');
    try {
      this.studio.render(m.tree, m.rules);
    } catch (e) {
      return this.error(e instanceof TreeRefused ? 'tree_refused' : 'render_failed');
    }
    if (surface !== this.surfaceId) {
      this.overlay.select(null);
      this.overlay.setPins([]);
    }
    if (surface !== this.surfaceId) this.artboard?.select(null);
    this.surfaceId = surface;
    this.revision = revision as number;
    this.drawn = { tree: m.tree, rules: m.rules };
    this.studio.setView(view as never);
    const accent = (m.accent ?? {}) as Record<string, unknown>;
    this.overlay.setAccent(accent.primary, accent.on_primary, {
      '--hermes-board': accent.board,
      '--hermes-on-surface-variant': accent.on_surface_variant,
      '--hermes-outline-variant': accent.outline_variant,
    });
    this.overlay.setReducedMotion(m.reduced_motion === true);
    void this.studio.packLoaded().then(() => this.overlay.layout());
    if (this.artboard) {
      const v = view as { widthClass: WidthClass; theme: Theme };
      this.artboard.setView(v.widthClass, v.theme);
      this.artboard.render(m.tree, m.rules);
    }
    this.rendered();
  }

  private rendered(): void {
    this.send('rendered', {
      surface_id: this.surfaceId,
      revision: this.revision,
      path: this.studio.applied?.path ?? 'adopted',
      parts: this.studio.parts(),
    });
  }

  /** A click in the single view, or in an artboard [frame] drawn by [studio]. */
  private onClick(event: MouseEvent, studio: Studio = this.studio, frame?: Frame): void {
    // A mock acts on nothing: links and buttons never navigate or submit.
    event.preventDefault();
    if (!this.commentMode || this.surfaceId === null) return;
    event.stopPropagation();
    const part = studio.partAt(event.target);
    if (!part) return;
    const mid = part.getAttribute('data-mid') ?? '';
    if (frame) this.artboard?.select(mid, frame);
    else this.overlay.select(mid);
    const label = labelOf(part);
    const box = studio.boxOf(part);
    this.send('pick', {
      surface_id: this.surfaceId,
      mid,
      label,
      box: { x: Math.round(box.x), y: Math.round(box.y), w: Math.round(box.w), h: Math.round(box.h) },
      ...(frame ? { frame: { state: frame.state, pack: frame.pack } } : {}),
    });
  }

  private error(code: string): void {
    this.send('error', { message: code });
  }
}
