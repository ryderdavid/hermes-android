/**
 * Wires the bridge, the store and the engine together, and offers the
 * engine-neutral editing commands the toolbar uses.
 */
import { Bridge } from '../bridge/bridge';
import { type Transport, createTransport, readChannel } from '../bridge/transport';
import { createEngine } from '../engine';
import type { CanvasEngine, EngineHost } from '../engine/types';
import { layoutOps } from '../layout/diagram';
import { boxOf, defaultSize, freeSpot } from '../model/geometry';
import { newElementId } from '../model/ids';
import { applyOps } from '../model/ops';
import type { CanvasElement, DocOp } from '../model/types';
import { CanvasStore } from '../sync/store';
import { applyInsets, applyTheme } from '../ui/theme';

export const EXPORT_MAX_SIDE = 2048;

export interface ControllerOptions {
  window: Window;
  transport?: Transport;
  engine?: CanvasEngine;
  debounceMs?: number;
}

export class Controller {
  readonly store: CanvasStore;
  readonly engine: CanvasEngine;
  readonly bridge: Bridge | null;
  readonly channel: string | null;
  private mounted = false;
  private container: HTMLElement | null = null;
  private renderErrorSent = false;
  private layingOut = false;
  private readonly win: Window;

  constructor(options: ControllerOptions) {
    this.win = options.window;
    this.channel = readChannel(this.win.location);
    this.engine = options.engine ?? createEngine(this.win.location.search);
    this.store = new CanvasStore({
      send: (message) => (this.bridge ? this.bridge.send(message) : false),
      debounceMs: options.debounceMs,
    });
    this.bridge = this.channel
      ? new Bridge({
          transport: options.transport ?? createTransport(this.win),
          channel: this.channel,
          onMessage: (message) => this.store.handle(message),
          onDrop: (reason, detail) => {
            // A message meant for this document that does not fit is worth reporting.
            if (reason === 'bad_shape') this.bridge?.send({ type: 'error', message: `dropped ${detail}` });
          },
        })
      : null;
    applyTheme(this.win.document.documentElement, this.store.getState().theme);
  }

  readonly host: EngineHost = {
    edit: (ops) => this.store.edit(ops),
    select: (ids) => this.store.select(ids),
    viewport: (viewport) => this.store.reportViewport(viewport),
    action: (name, id) => this.store.action(name, id),
    newId: (kind) => newElementId(this.store.getState().document, kind),
    notice: (text) => this.store.notify(text),
    renderError: () => this.reportRenderError(),
  };

  /**
   * Tells the app, once, that a view threw while drawing. The owner is shown
   * a retry; the message carries no detail, since an error's text may quote
   * the document.
   */
  reportRenderError(): void {
    if (this.renderErrorSent) return;
    this.renderErrorSent = true;
    this.bridge?.send({ type: 'error', message: 'render: the canvas could not be drawn' });
  }

  private mountEngine(container: HTMLElement): void {
    this.container = container;
    const state = this.store.getState();
    this.engine.mount(container, this.host, {
      document: state.document,
      facts: state.facts,
      images: state.images,
      mode: state.mode,
      theme: state.theme,
      selection: state.selection,
    });
  }

  get canEdit(): boolean {
    return this.engine.editable && this.store.getState().initialized && this.store.getState().mode === 'edit';
  }

  /**
   * Mounts the engine into `container`, then tells the app the page is ready.
   * Called again with another element, it only moves the engine there.
   */
  mount(container: HTMLElement): void {
    if (this.mounted) {
      // The page was drawn again after a render error: move the engine to
      // the new element, with the store's current state.
      if (container !== this.container) {
        this.engine.unmount();
        this.mountEngine(container);
      }
      return;
    }
    this.mounted = true;
    this.mountEngine(container);
    this.store.subscribe((event) => {
      const now = this.store.getState();
      switch (event.type) {
        case 'document':
          // The layout's own edit is drawn by the event that asked for it.
          if (this.layingOut) break;
          if (event.cause !== 'local') this.layOutDiagram();
          this.engine.setDocument(this.store.getState().document, { cause: event.cause, ops: event.ops });
          break;
        case 'facts':
          this.engine.setFacts(now.facts);
          break;
        case 'images':
          this.engine.setImages(now.images);
          break;
        case 'mode':
          this.engine.setMode(now.mode);
          if (this.layOutDiagram()) {
            this.engine.setDocument(this.store.getState().document, { cause: 'local', ops: [] });
          }
          break;
        case 'theme':
          applyTheme(this.win.document.documentElement, now.theme);
          this.engine.setTheme(now.theme);
          break;
        case 'selection':
          this.engine.setSelection(now.selection);
          break;
        case 'viewport_hint':
          this.engine.setViewport(event.viewport);
          break;
        case 'export_request':
          void this.exportPng(event.id);
          break;
        case 'insets':
          applyInsets(this.win.document.documentElement, now.insets);
          this.engine.setInsets(now.insets);
          break;
        default:
          break;
      }
    });
    this.bridge?.sendReady(this.engine.name, this.engine.version);
  }

  /**
   * Lays out a diagram the app converted into elements, once (openspec
   * `hermes-catalog-v1-1` C3-D8). It is saved as the owner's own edit, so it
   * needs edit mode; in read mode the elements wait, as the app placed
   * them, for the next time the page can edit. Returns whether it ran.
   */
  private layOutDiagram(): boolean {
    if (!this.canEdit) return false;
    const started = performance.now();
    const ops = layoutOps(this.store.getState().document);
    if (ops.length === 0) return false;
    try {
      // For the timing check (e2e); nothing reads it in the app.
      performance.measure('hermes-diagram-layout', { start: started, end: performance.now() });
    } catch {
      // A browser without User Timing level 3 still lays out.
    }
    this.layingOut = true;
    try {
      return this.store.edit(ops);
    } finally {
      this.layingOut = false;
    }
  }

  /** Replies with a PNG that fits in one bridge message. */
  async exportPng(id: string): Promise<void> {
    if (!this.bridge) return;
    try {
      for (let side = EXPORT_MAX_SIDE; side >= 256; side = Math.floor(side / 2)) {
        const url = await this.engine.exportPng(side);
        if (this.bridge.send({ type: 'export_result', id, png_data_url: url })) return;
      }
      this.bridge.send({ type: 'error', message: `export ${id}: the image does not fit in one message` });
    } catch (err) {
      this.bridge.send({ type: 'error', message: `export ${id}: ${err instanceof Error ? err.message : 'failed'}` });
    }
  }

  // ---- editing commands (engine-neutral) ----------------------------------

  private place(kind: string, extra: Record<string, unknown>, label: string): string | null {
    if (!this.canEdit) return null;
    const size = defaultSize(kind);
    const center = this.engine.getViewCenter();
    const state = this.store.getState();
    // In free space near the middle of the view, never on top of something.
    const spot = freeSpot(state.document, center, size);
    const id = this.host.newId(kind);
    const element: CanvasElement = {
      id,
      kind,
      label,
      x: spot.x,
      y: spot.y,
      w: size.w,
      h: size.h,
      ...extra,
    };
    if (!this.store.edit([{ op: 'create', element }])) return null;
    this.store.select([id]);
    return id;
  }

  addNode(): string | null {
    return this.place('node', {}, 'New node');
  }

  addNote(): string | null {
    return this.place('note', {}, 'New note');
  }

  addGroup(): string | null {
    return this.place('group', {}, 'Group');
  }

  addCard(refKind: string, refId: string, label: string): string | null {
    return this.place('card', { ref: { kind: refKind, id: refId } }, label);
  }

  /** Images the app has supplied that are not on the canvas yet. */
  unplacedImages(): string[] {
    const state = this.store.getState();
    const used = new Set(
      state.document.elements.filter((el) => el.kind === 'image').map((el) => el.image_id),
    );
    return Object.keys(state.images).filter((id) => !used.has(id));
  }

  placeImage(imageId: string): string | null {
    if (!Object.hasOwn(this.store.getState().images, imageId)) return null;
    return this.place('image', { image_id: imageId, alt: '' }, '');
  }

  /** A note attached to an image: its `parent` is the image. */
  attachNote(imageId: string): string | null {
    if (!this.canEdit) return null;
    const image = this.store.getState().document.elements.find((el) => el.id === imageId && el.kind === 'image');
    if (!image) return null;
    const box = boxOf(image);
    const size = { w: 160, h: 80 };
    const id = this.host.newId('note');
    const element: CanvasElement = {
      id,
      kind: 'note',
      label: 'Note',
      x: Math.round(box.x + box.w - size.w / 2),
      y: Math.round(box.y + 12),
      w: size.w,
      h: size.h,
      parent: imageId,
    };
    if (!this.store.edit([{ op: 'create', element }])) return null;
    this.store.select([id]);
    return id;
  }

  update(id: string, patch: Record<string, unknown>): boolean {
    if (!this.canEdit) return false;
    return this.store.edit([{ op: 'update', id, patch }]);
  }

  /** Deletes the selection. Edges already removed by a cascade are skipped. */
  deleteSelection(): boolean {
    if (!this.canEdit) return false;
    const state = this.store.getState();
    let doc = state.document;
    const ops: DocOp[] = [];
    for (const id of state.selection) {
      if (!doc.elements.some((el) => el.id === id)) continue;
      const op: DocOp = { op: 'delete', id };
      const result = applyOps(doc, [op], { enforceLimits: false });
      if (!result.ok) continue;
      doc = result.document;
      ops.push(op);
    }
    return ops.length > 0 && this.store.edit(ops);
  }

  /** Connects two selected elements, first to second. */
  connectSelection(): boolean {
    if (!this.canEdit) return false;
    const state = this.store.getState();
    const ends = state.selection.filter((id) => state.document.elements.some((el) => el.id === id && el.kind !== 'edge'));
    const [source, target] = ends;
    if (ends.length !== 2 || !source || !target) return false;
    return this.store.edit([{ op: 'connect', id: this.host.newId('edge'), source, target }]);
  }

  dispose(): void {
    if (this.mounted) this.engine.unmount();
    this.bridge?.close();
    this.store.dispose();
  }
}
