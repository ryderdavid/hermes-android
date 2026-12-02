/**
 * A deliberately small second engine: the same document, through the same
 * interface, as a plain accessible list. It is read-only. It exists to
 * prove that nothing in the document or the page depends on React Flow.
 */
import { useSyncExternalStore } from 'react';
import { type Root, createRoot } from 'react-dom/client';
import { ErrorBoundary } from '../../ui/ErrorBoundary';
import { rasterizeDocument } from '../../export/raster';
import { boundsOf, cardView, centerOf, edgesOf, formatReadAt, labelOf, positioned } from '../../model/geometry';
import {
  type CanvasDocument,
  type CanvasElement,
  type Facts,
  type Mode,
  type Theme,
  type Viewport,
  isKnownKind,
} from '../../model/types';
import type { CanvasEngine, DocumentChange, EngineHost, EngineInput } from '../types';

interface ListState {
  input: EngineInput;
  selectMore: boolean;
}

class ListModel {
  private listeners = new Set<() => void>();
  constructor(public state: ListState) {}
  get = (): ListState => this.state;
  subscribe = (listener: () => void): (() => void) => {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  };
  update(patch: Partial<ListState>): void {
    this.state = { ...this.state, ...patch };
    for (const listener of [...this.listeners]) listener();
  }
}

function describeElement(el: CanvasElement, facts: Facts): string {
  if (el.kind === 'card') {
    const view = cardView(el, facts);
    const reading = view.readAt ? `as of ${formatReadAt(view.readAt)}` : 'never read';
    return view.stale ? `Stale, last ${view.status}, ${reading}` : `${view.status}, ${reading}`;
  }
  if (el.kind === 'image') return typeof el.alt === 'string' ? el.alt : '';
  if (!isKnownKind(el.kind)) return 'Not drawn by this view';
  return '';
}

function ListView({ model, host }: { model: ListModel; host: EngineHost }) {
  const { input, selectMore } = useSyncExternalStore(model.subscribe, model.get);
  const doc = input.document;
  const byId = new Map(doc.elements.map((el) => [el.id, el] as const));
  const selected = new Set(input.selection);
  const nameOf = (id: unknown): string => {
    const el = typeof id === 'string' ? byId.get(id) : undefined;
    return el ? labelOf(el) || el.id : String(id);
  };
  const pick = (id: string) => {
    if (selectMore) host.select(selected.has(id) ? input.selection.filter((other) => other !== id) : [...input.selection, id]);
    else host.select(selected.has(id) && input.selection.length === 1 ? [] : [id]);
  };

  return (
    <div className="hc-list" data-testid="list-engine">
      <h2 className="hc-list-heading">Elements</h2>
      <ul className="hc-list-items" aria-label="Elements">
        {positioned(doc).map((el) => {
          const view = el.kind === 'card' ? cardView(el, input.facts) : null;
          const title = view ? view.title || el.id : labelOf(el) || el.id;
          const detail = describeElement(el, input.facts);
          const parent = typeof el.parent === 'string' ? nameOf(el.parent) : '';
          return (
            <li key={el.id} className={`hc-list-item${selected.has(el.id) ? ' is-selected' : ''}`} data-element-id={el.id}>
              <button type="button" className="hc-list-pick" aria-pressed={selected.has(el.id)} onClick={() => pick(el.id)}>
                <span className="hc-chip">{isKnownKind(el.kind) ? el.kind : `unknown: ${el.kind}`}</span>
                <span className="hc-list-title">{title}</span>
                {detail ? <span className="hc-list-detail">{detail}</span> : null}
                {parent ? <span className="hc-list-detail">in {parent}</span> : null}
              </button>
              {el.kind === 'card' ? (
                <span className="hc-list-actions">
                  <button type="button" className="hc-btn" aria-label={`Open ${title}`} onClick={() => host.action('open_ref', el.id)}>
                    Open
                  </button>
                  <button type="button" className="hc-btn" aria-label={`Ask about ${title}`} onClick={() => host.action('ask_about', el.id)}>
                    Ask about this
                  </button>
                  <button
                    type="button"
                    className="hc-btn"
                    aria-label={`Start a thread from ${title}`}
                    onClick={() => host.action('start_thread', el.id)}
                  >
                    Start a thread from this
                  </button>
                </span>
              ) : null}
            </li>
          );
        })}
      </ul>
      <h2 className="hc-list-heading">Connections</h2>
      <ul className="hc-list-items" aria-label="Connections">
        {edgesOf(doc).map((el) => (
          <li key={el.id} className={`hc-list-item${selected.has(el.id) ? ' is-selected' : ''}`} data-element-id={el.id}>
            <button type="button" className="hc-list-pick" aria-pressed={selected.has(el.id)} onClick={() => pick(el.id)}>
              <span className="hc-list-title">
                {nameOf(el.source)} {el.directed === false ? 'to and from' : 'to'} {nameOf(el.target)}
              </span>
              {labelOf(el) ? <span className="hc-list-detail">{labelOf(el)}</span> : null}
            </button>
          </li>
        ))}
      </ul>
    </div>
  );
}

export class ListEngine implements CanvasEngine {
  readonly name = 'list';
  readonly version = '1';
  readonly editable = false;

  private root: Root | null = null;
  private model: ListModel | null = null;
  private viewport: Viewport = { x: 0, y: 0, zoom: 1 };

  mount(container: HTMLElement, host: EngineHost, input: EngineInput): void {
    this.model = new ListModel({ input, selectMore: false });
    this.root = createRoot(container);
    this.root.render(
      <ErrorBoundary onError={() => host.renderError?.()}>
        <ListView model={this.model} host={host} />
      </ErrorBoundary>,
    );
  }

  unmount(): void {
    this.root?.unmount();
    this.root = null;
    this.model = null;
  }

  private patch(patch: Partial<EngineInput>): void {
    if (this.model) this.model.update({ input: { ...this.model.get().input, ...patch } });
  }

  setDocument(document: CanvasDocument, _change: DocumentChange): void {
    this.patch({ document });
  }
  setFacts(facts: Facts): void {
    this.patch({ facts });
  }
  setImages(images: Record<string, string>): void {
    this.patch({ images });
  }
  setMode(mode: Mode): void {
    this.patch({ mode });
  }
  setTheme(theme: Theme): void {
    this.patch({ theme });
  }
  setSelection(ids: string[]): void {
    this.patch({ selection: ids });
  }
  setSelectMore(on: boolean): void {
    this.model?.update({ selectMore: on });
  }
  setViewport(viewport: Viewport): void {
    this.viewport = viewport;
  }
  getViewport(): Viewport {
    return this.viewport;
  }
  getViewCenter(): { x: number; y: number } {
    const bounds = this.model ? boundsOf(this.model.get().input.document) : null;
    return bounds ? centerOf(bounds) : { x: 0, y: 0 };
  }
  fitView(): void {}
  setInsets(): void {}

  exportPng(maxSide: number): Promise<string> {
    if (!this.model) return Promise.reject(new Error('The canvas is not open'));
    const { document, facts, images, theme } = this.model.get().input;
    return rasterizeDocument(document, facts, images, theme, maxSide);
  }
}

