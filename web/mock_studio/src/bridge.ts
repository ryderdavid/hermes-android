// The typed bridge between the live Studio page and the app (CONTRACT.md).
// The host object is the trusted host's origin-scoped WebMessageListener:
// postMessage(string) to send, onmessage to receive. Every message carries
// v 1 and this page's channel; anything else is dropped.
import { Overlay, type Pin } from './overlay';
import { isView, labelOf, Studio, TreeRefused, type MockState, type Theme, type WidthClass } from './studio';

export const ENGINE = 'mock_studio';
export const ENGINE_VERSION = '1';
export const HOST_OBJECT_NAME = 'hermesCanvasHost';
const MAX_PINS = 200;

export type Host = { postMessage(message: string): void; onmessage: ((event: { data: unknown }) => void) | null };

type Inbound = Record<string, unknown> & { type: string };

function viewFrom(m: Record<string, unknown>): unknown {
  return { pack: m.pack, state: m.state as MockState, widthClass: m.width_class as WidthClass, theme: m.theme as Theme };
}

function pinsFrom(value: unknown): Pin[] | null {
  if (!Array.isArray(value) || value.length > MAX_PINS) return null;
  const pins: Pin[] = [];
  for (const p of value) {
    if (!p || typeof p !== 'object') return null;
    const { n, mid, status } = p as Record<string, unknown>;
    if (!Number.isInteger(n) || (n as number) < 1 || typeof mid !== 'string') return null;
    if (status !== 'unsent' && status !== 'open' && status !== 'done') return null;
    pins.push({ n: n as number, mid, status });
  }
  return pins;
}

export class Bridge {
  private surfaceId: string | null = null;
  private revision = 0;
  private commentMode = false;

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
        void this.studio.packLoaded().then(() => this.overlay.layout());
        return this.rendered();
      }
      case 'comment_mode':
        this.commentMode = m.on === true;
        if (!this.commentMode) this.overlay.select(null);
        return;
      case 'select':
        this.overlay.select(typeof m.mid === 'string' ? m.mid : null);
        return;
      case 'pins': {
        const pins = pinsFrom(m.pins);
        if (pins) this.overlay.setPins(pins);
        return;
      }
    }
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
    this.surfaceId = surface;
    this.revision = revision as number;
    this.studio.setView(view as never);
    this.overlay.setAccent((m.accent as Record<string, unknown> | undefined)?.primary,
      (m.accent as Record<string, unknown> | undefined)?.on_primary);
    this.overlay.setReducedMotion(m.reduced_motion === true);
    void this.studio.packLoaded().then(() => this.overlay.layout());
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

  private onClick(event: MouseEvent): void {
    // A mock acts on nothing: links and buttons never navigate or submit.
    event.preventDefault();
    if (!this.commentMode || this.surfaceId === null) return;
    event.stopPropagation();
    const part = this.studio.partAt(event.target);
    if (!part) return;
    const mid = part.getAttribute('data-mid') ?? '';
    this.overlay.select(mid);
    const label = labelOf(part);
    const box = this.studio.boxOf(part);
    this.send('pick', {
      surface_id: this.surfaceId,
      mid,
      label,
      box: { x: Math.round(box.x), y: Math.round(box.y), w: Math.round(box.w), h: Math.round(box.h) },
    });
  }

  private error(code: string): void {
    this.send('error', { message: code });
  }
}
