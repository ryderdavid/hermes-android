/**
 * The page's state and its sync with the gateway through the app.
 *
 * The document here is the engine-neutral contract document. It changes in
 * exactly three ways: the owner's own operations (applied at once, sent
 * later), operations the gateway accepted from someone else (`apply`), and
 * wholesale replacement (`init`, `reject`).
 *
 * Sending: operations wait in a queue for a short quiet period, then go
 * out as one batch. Only one batch is in flight at a time, so
 * `base_revision` is always the revision of the last `ack`, `apply`,
 * `reject` or `init`.
 */
import type { InboundMessage, OutboundMessage, RefOption } from '../bridge/messages';
import { LIMITS } from '../model/limits';
import { applyOps, applyOpsLenient, type OpError } from '../model/ops';
import { own } from '../model/safe';
import {
  type ActionName,
  type AnyOp,
  type CanvasDocument,
  type DocOp,
  type Facts,
  type Mode,
  type Insets,
  NO_INSETS,
  type Theme,
  type Viewport,
  isHintOp,
} from '../model/types';

export const EMPTY_DOCUMENT: CanvasDocument = { schema: 1, elements: [] };

export const FALLBACK_THEME: Theme = {
  dark: false,
  text_scale: 1,
  reduce_motion: false,
  colors: {},
};

export interface Notice {
  seq: number;
  text: string;
}

export interface CanvasState {
  /** False until the first `init`. */
  initialized: boolean;
  document: CanvasDocument;
  facts: Facts;
  images: Record<string, string>;
  revision: number;
  mode: Mode;
  theme: Theme;
  selection: string[];
  notice: Notice | null;
  /** Operations applied here that the gateway has not confirmed yet. */
  unsaved: number;
  /**
   * What the app offers for a new live card: `null` until the answer to the
   * newest request has arrived.
   */
  refOptions: RefOption[] | null;
  /** What the app's chrome and chat drawer cover (`insets`). */
  insets: Insets;
}

export type DocumentCause = 'init' | 'local' | 'remote' | 'reject';

export type StoreEvent =
  | { type: 'document'; cause: DocumentCause; ops: readonly DocOp[] }
  | { type: 'facts' }
  | { type: 'images' }
  | { type: 'mode' }
  | { type: 'theme' }
  | { type: 'selection' }
  | { type: 'notice' }
  | { type: 'sync' }
  | { type: 'viewport_hint'; viewport: Viewport }
  | { type: 'export_request'; id: string }
  | { type: 'ref_options' }
  | { type: 'insets' }
  | { type: 'back' };

export interface StoreOptions {
  send: (message: OutboundMessage) => boolean;
  /** Quiet period before a batch is sent. */
  debounceMs?: number;
}

type Listener = (event: StoreEvent) => void;

function sameIds(a: readonly string[], b: readonly string[]): boolean {
  return a.length === b.length && a.every((id, i) => id === b[i]);
}

function describe(error: OpError): string {
  switch (error.reason) {
    case 'limit_exceeded':
      return error.message;
    case 'duplicate_element':
      return 'That element already exists.';
    case 'unknown_element':
      return 'That element no longer exists.';
    default:
      return 'That change is not allowed.';
  }
}

/** Keyed by the `reason` of a `reject`, which is any string the app sends. */
const REJECT_TEXT: ReadonlyMap<string, string> = new Map([
  ['stale_revision', 'The canvas changed elsewhere. Your last change was not saved.'],
  ['limit_exceeded', 'The canvas is full. Your last change was not saved.'],
  ['unknown_surface', 'This canvas is no longer available.'],
]);

export class CanvasStore {
  private state: CanvasState = {
    initialized: false,
    document: EMPTY_DOCUMENT,
    facts: {},
    images: {},
    revision: 0,
    mode: 'read',
    theme: FALLBACK_THEME,
    selection: [],
    notice: null,
    unsaved: 0,
    refOptions: null,
    insets: NO_INSETS,
  };
  private listeners = new Set<Listener>();
  private queue: DocOp[] = [];
  private inflight: { seq: number; count: number } | null = null;
  private localSeq = 0;
  private noticeSeq = 0;
  private flushTimer: ReturnType<typeof setTimeout> | null = null;
  private viewportTimer: ReturnType<typeof setTimeout> | null = null;
  private lastSentSelection: string[] = [];
  private refRequestSeq = 0;
  private refRequestId: string | null = null;
  private readonly debounceMs: number;

  constructor(private readonly options: StoreOptions) {
    this.debounceMs = options.debounceMs ?? 300;
  }

  getState = (): CanvasState => this.state;

  subscribe = (listener: Listener): (() => void) => {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  };

  private set(patch: Partial<CanvasState>): void {
    this.state = { ...this.state, ...patch, unsaved: this.queue.length + (this.inflight?.count ?? 0) };
  }

  private emit(event: StoreEvent): void {
    for (const listener of [...this.listeners]) listener(event);
  }

  // ---- inbound -----------------------------------------------------------

  handle(message: InboundMessage): void {
    if (message.type !== 'init' && message.type !== 'theme' && message.type !== 'insets' && !this.state.initialized) {
      return;
    }
    switch (message.type) {
      case 'init': {
        this.queue = [];
        this.inflight = null;
        this.cancelFlush();
        const ids = new Set(message.document.elements.map((el) => el.id));
        this.set({
          initialized: true,
          document: message.document,
          facts: message.facts,
          images: message.images,
          revision: message.revision,
          mode: message.mode,
          theme: message.theme,
          selection: this.state.selection.filter((id) => ids.has(id)),
        });
        this.emit({ type: 'theme' });
        this.emit({ type: 'mode' });
        this.emit({ type: 'images' });
        this.emit({ type: 'facts' });
        this.emit({ type: 'document', cause: 'init', ops: [] });
        this.announceSelection();
        return;
      }
      case 'apply':
        this.applyRemote(message.ops, message.revision);
        return;
      case 'ack': {
        if (!this.inflight || this.inflight.seq !== message.local_seq) return;
        this.inflight = null;
        this.set({ revision: message.revision });
        this.emit({ type: 'sync' });
        this.flush();
        return;
      }
      case 'reject': {
        this.queue = [];
        this.inflight = null;
        this.cancelFlush();
        const ids = new Set(message.document.elements.map((el) => el.id));
        this.set({
          document: message.document,
          revision: message.revision,
          selection: this.state.selection.filter((id) => ids.has(id)),
        });
        this.emit({ type: 'document', cause: 'reject', ops: [] });
        this.announceSelection();
        this.notify(REJECT_TEXT.get(message.reason) ?? 'Your last change was not saved.');
        return;
      }
      case 'facts':
        this.set({ facts: { ...this.state.facts, ...message.facts } });
        this.emit({ type: 'facts' });
        return;
      case 'hint':
        if (message.select) this.select(message.select);
        if (message.viewport) this.emit({ type: 'viewport_hint', viewport: message.viewport });
        return;
      case 'set_mode':
        if (message.mode === this.state.mode) return;
        this.set({ mode: message.mode });
        this.emit({ type: 'mode' });
        return;
      case 'theme':
        this.set({ theme: message.theme });
        this.emit({ type: 'theme' });
        return;
      case 'image':
        this.set({ images: { ...this.state.images, [message.image_id]: message.data_url } });
        this.emit({ type: 'images' });
        return;
      case 'export_request':
        this.emit({ type: 'export_request', id: message.id });
        return;
      case 'insets': {
        const { top, right, bottom, left } = message;
        this.set({ insets: { top, right, bottom, left } });
        this.emit({ type: 'insets' });
        return;
      }
      case 'back':
        // System Back in the app: an open dialog closes (CONTRACT section 3).
        this.emit({ type: 'back' });
        return;
      case 'ref_options':
        // Only the answer to the newest request is used.
        if (message.id !== this.refRequestId) return;
        this.refRequestId = null;
        this.set({ refOptions: message.options });
        this.emit({ type: 'ref_options' });
        return;
    }
  }

  /** Operations accepted by the gateway from elsewhere. Never sent back. */
  private applyRemote(ops: readonly AnyOp[], revision: number): void {
    const docOps = ops.filter((op): op is DocOp => !isHintOp(op));
    const result = applyOpsLenient(this.state.document, docOps);
    const ids = new Set(result.document.elements.map((el) => el.id));
    this.set({
      document: result.document,
      revision,
      selection: this.state.selection.filter((id) => ids.has(id)),
    });
    this.emit({ type: 'document', cause: 'remote', ops: docOps });
    this.announceSelection();
    for (const op of ops) {
      if (op.op === 'select') this.select(op.ids);
      else if (op.op === 'set_viewport') {
        this.emit({ type: 'viewport_hint', viewport: { x: op.x, y: op.y, zoom: op.zoom } });
      }
    }
    if (result.skipped.length > 0) {
      this.options.send({
        type: 'error',
        message: `apply: ${result.skipped.length} operation(s) could not be applied (${result.skipped[0]?.reason})`,
      });
    }
  }

  // ---- the owner's edits -------------------------------------------------

  /**
   * Applies the owner's operations at once and queues them for sending.
   * Returns false, with a notice, when they are not allowed.
   */
  edit(ops: readonly DocOp[]): boolean {
    if (!this.state.initialized || this.state.mode !== 'edit') return false;
    if (ops.length === 0) return true;
    const result = applyOps(this.state.document, ops);
    if (!result.ok) {
      this.notify(describe(result.error));
      // Lets the engine drop whatever it was showing for the refused edit.
      this.emit({ type: 'document', cause: 'local', ops: [] });
      return false;
    }
    for (const op of ops) this.enqueue(op);
    const ids = new Set(result.document.elements.map((el) => el.id));
    this.set({
      document: result.document,
      selection: this.state.selection.filter((id) => ids.has(id)),
    });
    this.emit({ type: 'document', cause: 'local', ops });
    this.announceSelection();
    this.scheduleFlush();
    return true;
  }

  /**
   * Saves the engine's private layout block (`null` removes it) as a
   * `set_engine_data` operation, sent like any other edit. Only the engine
   * that owns the block calls this; a foreign block is otherwise kept as
   * it came.
   */
  setEngineData(engineData: Record<string, unknown> | null): boolean {
    return this.edit([{ op: 'set_engine_data', engine_data: engineData }]);
  }

  /** Consecutive updates of one element travel as one update. */
  private enqueue(op: DocOp): void {
    const last = this.queue[this.queue.length - 1];
    if (op.op === 'update' && last && last.op === 'update' && last.id === op.id) {
      this.queue[this.queue.length - 1] = { ...last, patch: { ...last.patch, ...op.patch } };
      return;
    }
    // Each one replaces the block whole, so only the newest need travel.
    if (op.op === 'set_engine_data' && last && last.op === 'set_engine_data') {
      this.queue[this.queue.length - 1] = op;
      return;
    }
    this.queue.push(op);
  }

  private scheduleFlush(): void {
    this.cancelFlush();
    this.flushTimer = setTimeout(() => {
      this.flushTimer = null;
      this.flush();
    }, this.debounceMs);
  }

  private cancelFlush(): void {
    if (this.flushTimer !== null) clearTimeout(this.flushTimer);
    this.flushTimer = null;
  }

  /** Sends the next batch if nothing is in flight. */
  flush(): void {
    if (this.inflight || this.queue.length === 0 || this.flushTimer !== null) return;
    let count = Math.min(this.queue.length, LIMITS.ops_per_batch);
    while (count > 0) {
      const sent = this.options.send({
        type: 'ops',
        ops: this.queue.slice(0, count),
        local_seq: this.localSeq + 1,
        base_revision: this.state.revision,
      });
      if (sent) break;
      count = Math.floor(count / 2);
    }
    if (count === 0) {
      this.queue = [];
      this.set({});
      this.notify('A change was too large to save.');
      this.options.send({ type: 'error', message: 'ops: a batch is over the message size limit' });
      return;
    }
    this.localSeq += 1;
    this.queue = this.queue.slice(count);
    this.inflight = { seq: this.localSeq, count };
    this.set({});
    this.emit({ type: 'sync' });
  }

  // ---- view state --------------------------------------------------------

  select(ids: readonly string[]): void {
    const present = new Set(this.state.document.elements.map((el) => el.id));
    const next = [...new Set(ids)].filter((id) => present.has(id));
    if (sameIds(next, this.state.selection)) return;
    this.set({ selection: next });
    this.announceSelection();
  }

  /** The label the agent is given for an element. */
  labelOf(id: string): string {
    const el = this.state.document.elements.find((e) => e.id === id);
    if (!el) return '';
    if (typeof el.label === 'string' && el.label !== '') return el.label;
    const title = own(this.state.facts, id)?.title;
    return typeof title === 'string' ? title : '';
  }

  private announceSelection(): void {
    const ids = this.state.selection;
    this.emit({ type: 'selection' });
    if (sameIds(ids, this.lastSentSelection)) return;
    this.lastSentSelection = ids;
    this.options.send({ type: 'selection', ids, labels: ids.map((id) => this.labelOf(id)) });
  }

  reportViewport(viewport: Viewport): void {
    if (this.viewportTimer !== null) clearTimeout(this.viewportTimer);
    this.viewportTimer = setTimeout(() => {
      this.viewportTimer = null;
      this.options.send({ type: 'viewport', x: viewport.x, y: viewport.y, zoom: viewport.zoom });
    }, this.debounceMs);
  }

  action(name: ActionName, elementId: string): void {
    if (!this.state.document.elements.some((el) => el.id === elementId)) return;
    this.options.send({ type: 'action', name, element_id: elementId });
  }

  /**
   * Asks the app what of this chat a live card can show (its threads, the
   * session). The answer arrives as `ref_options` and lands in
   * `state.refOptions`; an app that does not answer leaves it `null`.
   */
  requestRefOptions(): void {
    this.refRequestSeq += 1;
    this.refRequestId = `r${this.refRequestSeq}`;
    this.set({ refOptions: null });
    this.emit({ type: 'ref_options' });
    this.options.send({ type: 'ref_options_request', id: this.refRequestId });
  }

  notify(text: string): void {
    this.noticeSeq += 1;
    this.set({ notice: { seq: this.noticeSeq, text } });
    this.emit({ type: 'notice' });
  }

  dismissNotice(seq: number): void {
    if (this.state.notice?.seq !== seq) return;
    this.set({ notice: null });
    this.emit({ type: 'notice' });
  }

  dispose(): void {
    this.cancelFlush();
    if (this.viewportTimer !== null) clearTimeout(this.viewportTimer);
    this.listeners.clear();
  }
}
