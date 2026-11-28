import { act } from '@testing-library/react';
import { vi } from 'vitest';
import { Controller } from '../src/app/controller';
import type { Transport } from '../src/bridge/transport';
import type { CanvasEngine, EngineHost, EngineInput } from '../src/engine/types';
import type { ActionName, DocOp, Viewport } from '../src/model/types';
import { CHANNEL, envelope, lightTheme, sampleDocument, sampleFacts, sampleImages } from './fixtures';

export class FakeTransport implements Transport {
  readonly kind = 'none' as const;
  sent: Record<string, unknown>[] = [];
  private receiver: ((text: string) => void) | null = null;
  send(text: string): void {
    this.sent.push(JSON.parse(text) as Record<string, unknown>);
  }
  listen(receiver: (text: string) => void): void {
    this.receiver = receiver;
  }
  close(): void {
    this.receiver = null;
  }
  /** Delivers a message from the app, inside act so React settles. */
  deliver(body: Record<string, unknown>, channel = CHANNEL): void {
    act(() => this.receiver?.(envelope(body, channel)));
  }
  deliverRaw(text: string): void {
    act(() => this.receiver?.(text));
  }
  ofType(type: string): Record<string, unknown>[] {
    return this.sent.filter((m) => m.type === type);
  }
}

export function fakeWindow(search = `?channel=${CHANNEL}`): Window {
  return {
    location: { search, hash: '', origin: 'http://localhost' },
    document,
  } as unknown as Window;
}

export function makeController(options: { search?: string; engine?: CanvasEngine } = {}) {
  const transport = new FakeTransport();
  const controller = new Controller({
    window: fakeWindow(options.search),
    transport,
    engine: options.engine,
    debounceMs: 300,
  });
  return { controller, transport };
}

export interface RecordingHost extends EngineHost {
  edits: DocOp[][];
  selections: string[][];
  actions: [ActionName, string][];
  viewports: Viewport[];
}

export function recordingHost(): RecordingHost {
  let n = 0;
  const host: RecordingHost = {
    edits: [],
    selections: [],
    actions: [],
    viewports: [],
    edit: vi.fn((ops: DocOp[]) => {
      host.edits.push(ops);
      return true;
    }),
    select: (ids) => void host.selections.push(ids),
    viewport: (v) => void host.viewports.push(v),
    action: (name, id) => void host.actions.push([name, id]),
    newId: (kind) => `${kind[0]}_test${++n}`,
    notice: () => {},
  };
  return host;
}

export function sampleInput(overrides: Partial<EngineInput> = {}): EngineInput {
  return {
    document: sampleDocument(),
    facts: sampleFacts(),
    images: { img_shot_1: sampleImages().img_shot_1 as string },
    mode: 'edit',
    theme: lightTheme(),
    selection: [],
    ...overrides,
  };
}

export function mountEngine(engine: CanvasEngine, input: EngineInput = sampleInput()) {
  const container = document.createElement('div');
  document.body.appendChild(container);
  const host = recordingHost();
  act(() => engine.mount(container, host, input));
  return {
    container,
    host,
    unmount: () => {
      act(() => engine.unmount());
      container.remove();
    },
  };
}
