// The typed bridge between the Vega-Lite page and the app (CONTRACT.md). The
// host object is the trusted host's origin-scoped WebMessageListener:
// postMessage(string) to send, onmessage to receive. Every message carries
// v 1 and this page's channel; anything else is dropped.
import { version as vegaLiteVersion } from 'vega-lite';
import { Chart, type Mode } from './view';
import { parseTheme, parseWrapper, Refused } from './wrapper';

export const ENGINE = 'vega_lite';
export const ENGINE_VERSION = vegaLiteVersion;
export const HOST_OBJECT_NAME = 'hermesCanvasHost';
const MAX_MESSAGE = 524288;

export type Host = { postMessage(message: string): void; onmessage: ((event: { data: unknown }) => void) | null };

type Inbound = Record<string, unknown> & { type: string };

export class Bridge {
  /** Each render gets a number; a slower earlier one reports nothing. */
  private seq = 0;

  constructor(
    private readonly host: Host,
    private readonly channel: string,
    private readonly chart: Chart,
  ) {}

  start(): void {
    this.host.onmessage = (event) => this.receive(event.data);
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
    if (typeof data !== 'string' || data.length > MAX_MESSAGE) return;
    let m: Inbound;
    try {
      m = JSON.parse(data) as Inbound;
    } catch {
      return;
    }
    if (!m || typeof m !== 'object' || m.v !== 1 || m.channel !== this.channel || typeof m.type !== 'string') return;
    if (m.type === 'render') void this.render(m);
    else if (m.type === 'clear') {
      this.seq++;
      this.chart.clear();
    }
  }

  private async render(m: Inbound): Promise<void> {
    const seq = ++this.seq;
    const surface = m.surface_id;
    const revision = m.revision;
    if (typeof surface !== 'string' || !surface || surface.length > 128) return this.error(null, 'bad_render');
    if (!Number.isInteger(revision) || (revision as number) < 1) return this.error(surface, 'bad_render');
    const mode: Mode = m.mode === 'poster' ? 'poster' : 'live';
    try {
      const wrapper = parseWrapper(m.payload);
      const theme = parseTheme(m.theme);
      const drawn = await this.chart.render(wrapper, theme, mode);
      if (seq !== this.seq) return;
      this.send('rendered', { surface_id: surface, revision, width: drawn.width, height: drawn.height });
    } catch (e) {
      if (seq !== this.seq) return;
      this.chart.clear();
      this.error(surface, e instanceof Refused ? e.code : 'render_failed');
    }
  }

  private error(surface: string | null, code: string): void {
    this.send('error', { ...(surface ? { surface_id: surface } : {}), message: code });
  }
}
