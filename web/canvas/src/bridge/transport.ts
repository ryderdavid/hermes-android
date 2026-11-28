/**
 * The raw string channel between the page and its host.
 *
 * Real transport: the host injects a JavaScript object named
 * `hermesCanvasHost` with the Android WebMessageListener shape:
 * `postMessage(string)` to send, and an `onmessage` property that the page
 * sets to a function taking an event whose `data` is a string.
 *
 * Fallback: when that object is absent and the page is framed, messages go
 * through `window.parent.postMessage` (tests and the dev harness).
 */
export interface Transport {
  readonly kind: 'host-object' | 'parent-frame' | 'none';
  send(text: string): void;
  /** Sets the single receiver for raw inbound strings. */
  listen(receiver: (text: string) => void): void;
  close(): void;
}

export interface HostObject {
  postMessage(message: string): void;
  onmessage: ((event: { data: unknown }) => void) | null;
}

export const HOST_OBJECT_NAME = 'hermesCanvasHost';

function isHostObject(value: unknown): value is HostObject {
  return (
    typeof value === 'object' &&
    value !== null &&
    typeof (value as { postMessage?: unknown }).postMessage === 'function'
  );
}

export class HostObjectTransport implements Transport {
  readonly kind = 'host-object' as const;
  constructor(private readonly host: HostObject) {}

  send(text: string): void {
    this.host.postMessage(text);
  }

  listen(receiver: (text: string) => void): void {
    this.host.onmessage = (event) => {
      if (event && typeof event.data === 'string') receiver(event.data);
    };
  }

  close(): void {
    this.host.onmessage = null;
  }
}

export class ParentFrameTransport implements Transport {
  readonly kind = 'parent-frame' as const;
  private handler: ((event: MessageEvent) => void) | null = null;

  constructor(private readonly win: Window) {}

  /** Same origin when the page has one, otherwise any (file and sandboxed frames). */
  private targetOrigin(): string {
    const origin = this.win.location.origin;
    return origin && origin !== 'null' ? origin : '*';
  }

  send(text: string): void {
    this.win.parent.postMessage(text, this.targetOrigin());
  }

  listen(receiver: (text: string) => void): void {
    this.close();
    const expected = this.targetOrigin();
    this.handler = (event: MessageEvent) => {
      if (event.source !== this.win.parent) return;
      if (expected !== '*' && event.origin !== expected) return;
      if (typeof event.data === 'string') receiver(event.data);
    };
    this.win.addEventListener('message', this.handler);
  }

  close(): void {
    if (this.handler) this.win.removeEventListener('message', this.handler);
    this.handler = null;
  }
}

export class NullTransport implements Transport {
  readonly kind = 'none' as const;
  send(): void {}
  listen(): void {}
  close(): void {}
}

export function createTransport(win: Window): Transport {
  const host = (win as unknown as Record<string, unknown>)[HOST_OBJECT_NAME];
  if (isHostObject(host)) return new HostObjectTransport(host);
  if (win.parent && win.parent !== win) return new ParentFrameTransport(win);
  return new NullTransport();
}

const CHANNEL_PATTERN = /^[A-Za-z0-9._~-]{1,128}$/;

/** Reads the channel id from `?channel=` or `#channel=`. */
export function readChannel(loc: { search: string; hash: string }): string | null {
  const fromQuery = new URLSearchParams(loc.search).get('channel');
  const fromHash = new URLSearchParams(loc.hash.replace(/^#/, '')).get('channel');
  const channel = fromQuery ?? fromHash;
  return channel && CHANNEL_PATTERN.test(channel) ? channel : null;
}
