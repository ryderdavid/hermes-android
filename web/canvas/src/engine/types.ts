/**
 * The engine boundary (design D14). An engine draws a contract document
 * and turns the owner's gestures into contract operations. Everything that
 * crosses this interface is engine-neutral: the document, facts, modes,
 * themes, operations, element ids and a canvas-unit viewport.
 *
 * An engine never owns the document. It is handed each new document and
 * asks its host to apply operations; the host answers by handing back the
 * resulting document (or the unchanged one if the edit was refused).
 */
import type {
  Insets,
  ActionName,
  CanvasDocument,
  DocOp,
  Facts,
  Mode,
  Theme,
  Viewport,
} from '../model/types';

export interface EngineInput {
  document: CanvasDocument;
  facts: Facts;
  /** image_id to data URL. */
  images: Record<string, string>;
  mode: Mode;
  theme: Theme;
  selection: string[];
}

/** Why the document changed, with the operations when there are any. */
export interface DocumentChange {
  cause: 'init' | 'local' | 'remote' | 'reject';
  ops: readonly DocOp[];
}

/** What an engine may ask of the page around it. */
export interface EngineHost {
  /** The owner edited. Returns false if the edit was refused. */
  edit(ops: DocOp[]): boolean;
  /** The owner changed the selection. */
  select(ids: string[]): void;
  /** The owner panned or zoomed. */
  viewport(viewport: Viewport): void;
  /** The owner chose an explicit action on a live card. */
  action(name: ActionName, elementId: string): void;
  /** A fresh element id that is free in the current document. */
  newId(kind: string): string;
  /** A short message for the owner. */
  notice(text: string): void;
  /** The engine's own view threw while drawing and shows the retry state. */
  renderError?(): void;
}

export interface CanvasEngine {
  readonly name: string;
  readonly version: string;
  /** False for an engine that only displays. */
  readonly editable: boolean;

  mount(container: HTMLElement, host: EngineHost, input: EngineInput): void;
  unmount(): void;

  /** A new document: after `init`, a local edit, remote operations or a reject. */
  setDocument(document: CanvasDocument, change: DocumentChange): void;
  setFacts(facts: Facts): void;
  setImages(images: Record<string, string>): void;
  setMode(mode: Mode): void;
  setTheme(theme: Theme): void;
  setSelection(ids: string[]): void;
  /** When on, a tap adds to or removes from the selection. */
  setSelectMore(on: boolean): void;
  /** A viewport hint from the agent or the app. */
  setViewport(viewport: Viewport): void;

  getViewport(): Viewport;
  /** The canvas point at the middle of the view: where new elements go. */
  getViewCenter(): { x: number; y: number };
  /**
   * Shows the whole document, however far that zooms out. (Opening a
   * document fits it too, but never below a readable zoom.)
   */
  fitView(): void;
  /**
   * What the app covers of the page: fitting and the view's middle use only
   * the part that stays visible.
   */
  setInsets(insets: Insets): void;

  /** A PNG data URL of the whole document, at most `maxSide` pixels long. */
  exportPng(maxSide: number): Promise<string>;
}
