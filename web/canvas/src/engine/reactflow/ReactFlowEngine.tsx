/**
 * The React Flow engine. React Flow owns only what is on screen right now
 * (a drag in progress, the pan and zoom). The document is handed in, and
 * every finished gesture leaves as contract operations through the host.
 */
import {
  Background,
  type Connection,
  ConnectionMode,
  type EdgeTypes,
  type NodeChange,
  type NodeTypes,
  ReactFlow,
  type ReactFlowInstance,
  ReactFlowProvider,
  applyNodeChanges,
  getViewportForBounds,
  useReactFlow,
  useViewport,
} from '@xyflow/react';
import { useCallback, useEffect, useMemo, useRef, useState, useSyncExternalStore } from 'react';
import { type Root, createRoot } from 'react-dom/client';
import { rasterizeDocument } from '../../export/raster';
import { boundsOf, centerOf, labelOf } from '../../model/geometry';
import { own } from '../../model/safe';
import { type CanvasDocument, type Facts, type Insets, type Mode, NO_INSETS, type Theme, type Viewport } from '../../model/types';
import { ErrorBoundary } from '../../ui/ErrorBoundary';
import type { CanvasEngine, DocumentChange, EngineHost, EngineInput } from '../types';
import { FloatingEdge } from './FloatingEdge';
import {
  EDGE_TYPE,
  type FlowEdge,
  type FlowNode,
  NODE_TYPE_FOR_KIND,
  PLACEHOLDER_TYPE,
  descendantsOf,
  fromFlowViewport,
  geometryOps,
  toFlow,
  toFlowViewport,
} from './mapping';
import {
  CardNode,
  GroupNode,
  ImageNode,
  type NodeActions,
  NodeActionsContext,
  NoteNode,
  PlaceholderNode,
  ShapeNode,
} from './nodes';


const nodeTypes: NodeTypes = {
  [NODE_TYPE_FOR_KIND.node as string]: ShapeNode,
  [NODE_TYPE_FOR_KIND.note as string]: NoteNode,
  [NODE_TYPE_FOR_KIND.image as string]: ImageNode,
  [NODE_TYPE_FOR_KIND.group as string]: GroupNode,
  [NODE_TYPE_FOR_KIND.card as string]: CardNode,
  [PLACEHOLDER_TYPE]: PlaceholderNode,
};
const edgeTypes: EdgeTypes = { [EDGE_TYPE]: FloatingEdge };

/** The opening zoom keeps labels readable: never below half size. */
const FIT = { padding: 0.15, minZoom: 0.5, maxZoom: 1.25 };
/** The pane's own zoom range. "Show the whole canvas" may go down to its floor. */
const ZOOM = { min: 0.2, max: 3 };

interface ViewState {
  input: EngineInput;
  selectMore: boolean;
  /** Rises whenever the document was replaced or edited from outside React Flow. */
  docVersion: number;
}

/** A tiny store that carries the engine's inputs into its React tree. */
class ViewModel {
  private listeners = new Set<() => void>();
  state: ViewState;

  constructor(input: EngineInput) {
    this.state = { input, selectMore: false, docVersion: 0 };
  }

  get = (): ViewState => this.state;

  subscribe = (listener: () => void): (() => void) => {
    this.listeners.add(listener);
    return () => this.listeners.delete(listener);
  };

  update(patch: Partial<ViewState>): void {
    this.state = { ...this.state, ...patch };
    for (const listener of [...this.listeners]) listener();
  }

  patchInput(patch: Partial<EngineInput>, bump = false): void {
    this.update({
      input: { ...this.state.input, ...patch },
      docVersion: this.state.docVersion + (bump ? 1 : 0),
    });
  }
}

/** Publishes 1/zoom as a CSS variable so touch areas keep their size on screen. */
function ZoomVariable({ target }: { target: { current: HTMLDivElement | null } }) {
  const { zoom } = useViewport();
  useEffect(() => {
    target.current?.style.setProperty('--hc-inv-zoom', String(Math.round((1 / (zoom || 1)) * 1000) / 1000));
  }, [target, zoom]);
  return null;
}

/**
 * Two fingers zoom wherever they land. Elements are `nopan` so that one
 * finger can drag them, and React Flow's own pinch ignores every finger
 * that starts on a `nopan` element, so on a canvas covered with elements a
 * pinch did nothing. While two or more fingers are down this takes the
 * gesture: React Flow sees neither the extra fingers nor any movement,
 * only the lifts, so a pan or drag begun by the first finger ends where it
 * was. One viewport report is sent when the last finger lifts.
 */
function PinchAnywhere({
  target,
  pinching,
  onEnd,
}: {
  target: { current: HTMLDivElement | null };
  pinching: { current: boolean };
  onEnd: () => void;
}) {
  const flow = useReactFlow<FlowNode, FlowEdge>();
  useEffect(() => {
    const el = target.current;
    if (!el) return undefined;
    let start: { ids: [number, number]; d: number; mx: number; my: number; vp: { x: number; y: number; zoom: number } } | null = null;
    const local = (t: Touch) => {
      const rect = (el.querySelector('.react-flow') ?? el).getBoundingClientRect();
      return { x: t.clientX - rect.left, y: t.clientY - rect.top };
    };
    const find = (list: TouchList, id: number): Touch | null => {
      for (let i = 0; i < list.length; i++) if (list[i]?.identifier === id) return list[i] ?? null;
      return null;
    };
    const measure = (a: Touch, b: Touch) => {
      const p = local(a);
      const q = local(b);
      return { d: Math.hypot(q.x - p.x, q.y - p.y), mx: (p.x + q.x) / 2, my: (p.y + q.y) / 2 };
    };
    const onStart = (e: TouchEvent) => {
      if (!pinching.current && e.touches.length >= 2) {
        const a = e.touches[0];
        const b = e.touches[1];
        if (!a || !b) return;
        const m = measure(a, b);
        if (m.d < 1) return;
        pinching.current = true;
        start = { ids: [a.identifier, b.identifier], ...m, vp: flow.getViewport() };
      }
      if (pinching.current) e.stopPropagation();
    };
    const onMove = (e: TouchEvent) => {
      if (!pinching.current) return;
      e.stopPropagation();
      if (e.cancelable) e.preventDefault();
      if (!start) return;
      const a = find(e.touches, start.ids[0]);
      const b = find(e.touches, start.ids[1]);
      if (!a || !b) return;
      const m = measure(a, b);
      const zoom = Math.min(ZOOM.max, Math.max(ZOOM.min, start.vp.zoom * (m.d / start.d)));
      // The canvas point under the fingers' first midpoint follows the midpoint.
      const px = (start.mx - start.vp.x) / start.vp.zoom;
      const py = (start.my - start.vp.y) / start.vp.zoom;
      void flow.setViewport({ x: m.mx - px * zoom, y: m.my - py * zoom, zoom }, { duration: 0 });
    };
    const onLift = (e: TouchEvent) => {
      // Lifts always reach React Flow, so whatever it began also ends.
      if (!pinching.current) return;
      if (start && (!find(e.touches, start.ids[0]) || !find(e.touches, start.ids[1]))) start = null;
      if (e.touches.length === 0) {
        pinching.current = false;
        start = null;
        onEnd();
      }
    };
    const capture = { capture: true, passive: false } as const;
    el.addEventListener('touchstart', onStart, capture);
    el.addEventListener('touchmove', onMove, capture);
    el.addEventListener('touchend', onLift, capture);
    el.addEventListener('touchcancel', onLift, capture);
    return () => {
      el.removeEventListener('touchstart', onStart, capture);
      el.removeEventListener('touchmove', onMove, capture);
      el.removeEventListener('touchend', onLift, capture);
      el.removeEventListener('touchcancel', onLift, capture);
      pinching.current = false;
    };
  }, [flow, onEnd, pinching, target]);
  return null;
}

interface FlowViewProps {
  model: ViewModel;
  host: EngineHost;
  onInstance: (instance: ReactFlowInstance<FlowNode, FlowEdge> | null) => void;
  lastHint: { current: Viewport | null };
}

function FlowView({ model, host, onInstance, lastHint }: FlowViewProps) {
  const view = useSyncExternalStore(model.subscribe, model.get);
  const { input } = view;
  const editable = input.mode === 'edit';

  const [nodes, setNodes] = useState<FlowNode[]>([]);
  const nodesRef = useRef<FlowNode[]>([]);
  const [connecting, setConnecting] = useState(false);
  const [menuFor, setMenuFor] = useState<string | null>(null);
  const wrapperRef = useRef<HTMLDivElement | null>(null);

  const flow = useMemo(
    () =>
      toFlow(
        {
          document: input.document,
          facts: input.facts,
          images: input.images,
          mode: input.mode,
          selection: input.selection,
        },
        nodesRef.current,
      ),
    // docVersion makes a refused edit redraw from the unchanged document.
    // eslint-disable-next-line react-hooks/exhaustive-deps
    [input.document, input.facts, input.images, input.mode, input.selection, view.docVersion],
  );

  useEffect(() => {
    nodesRef.current = flow.nodes;
    setNodes(flow.nodes);
  }, [flow]);

  useEffect(() => {
    if (menuFor && !input.document.elements.some((el) => el.id === menuFor)) setMenuFor(null);
  }, [input.document, menuFor]);

  const onNodesChange = useCallback(
    (changes: NodeChange<FlowNode>[]) => {
      // Selection and removal belong to the page, not to React Flow.
      const kept = changes.filter((c) => c.type !== 'select' && c.type !== 'remove' && c.type !== 'add' && c.type !== 'replace');
      if (kept.length === 0) return;
      const before = nodesRef.current;
      let next = applyNodeChanges(kept, before);
      // Children follow a moved group or image (coordinates are absolute).
      const moved = new Map<string, { dx: number; dy: number }>();
      for (const change of kept) {
        if (change.type !== 'position' || !change.position) continue;
        const old = before.find((n) => n.id === change.id);
        if (!old) continue;
        const dx = change.position.x - old.position.x;
        const dy = change.position.y - old.position.y;
        if (dx !== 0 || dy !== 0) moved.set(change.id, { dx, dy });
      }
      if (moved.size > 0) {
        const shift = new Map<string, { dx: number; dy: number }>();
        const doc = model.get().input.document;
        for (const [id, delta] of moved) {
          for (const childId of descendantsOf(doc, id)) {
            if (!moved.has(childId) && !shift.has(childId)) shift.set(childId, delta);
          }
        }
        if (shift.size > 0) {
          next = next.map((n) => {
            const delta = shift.get(n.id);
            return delta ? { ...n, position: { x: n.position.x + delta.dx, y: n.position.y + delta.dy } } : n;
          });
        }
      }
      nodesRef.current = next;
      setNodes(next);
    },
    [model],
  );

  /** Sends every difference between what is drawn and the document. */
  const commitGeometry = useCallback(
    (dragged: readonly string[]) => {
      const doc = model.get().input.document;
      const ops = geometryOps(doc, nodesRef.current, dragged);
      if (ops.length > 0) host.edit(ops);
    },
    [host, model],
  );

  const pick = useCallback(
    (id: string) => {
      const current = model.get().input.selection;
      if (model.get().selectMore) {
        host.select(current.includes(id) ? current.filter((other) => other !== id) : [...current, id]);
      } else {
        host.select([id]);
      }
    },
    [host, model],
  );

  const onConnect = useCallback(
    (connection: Connection) => {
      setConnecting(false);
      if (!connection.source || !connection.target || connection.source === connection.target) return;
      host.edit([{ op: 'connect', id: host.newId('edge'), source: connection.source, target: connection.target }]);
    },
    [host],
  );

  const actions = useMemo<NodeActions>(
    () => ({
      resized: () => commitGeometry([]),
      action: (name, id) => host.action(name, id),
      openMenu: (id) => setMenuFor(id),
    }),
    [commitGeometry, host],
  );

  const pinching = useRef(false);
  const lastReported = useRef<Viewport | null>(null);
  const same = (a: Viewport | null, b: Viewport) =>
    a !== null && Math.abs(a.x - b.x) < 0.5 && Math.abs(a.y - b.y) < 0.5 && Math.abs(a.zoom - b.zoom) < 0.002;

  const reportMove = useCallback(
    (_event: unknown, flowViewport: { x: number; y: number; zoom: number }) => {
      // A pinch reports once, when its last finger lifts.
      if (pinching.current) return;
      const viewport = fromFlowViewport(flowViewport);
      if (same(lastHint.current, viewport)) return;
      lastHint.current = null;
      if (same(lastReported.current, viewport)) return;
      lastReported.current = viewport;
      host.viewport(viewport);
    },
    [host, lastHint],
  );
  const { getViewport } = useReactFlow<FlowNode, FlowEdge>();
  const pinchEnded = useCallback(() => reportMove(null, getViewport()), [getViewport, reportMove]);

  const menuElement = menuFor ? input.document.elements.find((el) => el.id === menuFor) : undefined;
  const menuName = menuElement ? own(input.facts, menuElement.id)?.title || labelOf(menuElement) || menuElement.id : '';

  return (
    <div ref={wrapperRef} className={`hc-flow${connecting ? ' is-connecting' : ''}${editable ? '' : ' is-read'}`}>
      <NodeActionsContext.Provider value={actions}>
        <ReactFlow<FlowNode, FlowEdge>
          nodes={nodes}
          edges={flow.edges}
          nodeTypes={nodeTypes}
          edgeTypes={edgeTypes}
          colorMode={input.theme.dark ? 'dark' : 'light'}
          onInit={onInstance}
          onNodesChange={onNodesChange}
          onNodeClick={(_e, node) => pick(node.id)}
          onEdgeClick={(_e, edge) => pick(edge.id)}
          onPaneClick={() => {
            setConnecting(false);
            if (!model.get().selectMore) host.select([]);
          }}
          onNodeDragStop={(_e, _node, dragged) => commitGeometry(dragged.map((n) => n.id))}
          onConnect={onConnect}
          onConnectStart={() => setConnecting(true)}
          onConnectEnd={() => setConnecting(false)}
          onClickConnectStart={() => setConnecting(true)}
          onClickConnectEnd={() => setConnecting(false)}
          onMoveEnd={reportMove}
          isValidConnection={(c) => c.source !== c.target}
          connectionMode={ConnectionMode.Loose}
          connectOnClick={editable}
          connectionRadius={32}
          nodesDraggable={editable}
          nodesConnectable={editable}
          edgesReconnectable={false}
          elementsSelectable
          selectNodesOnDrag={false}
          nodeDragThreshold={4}
          nodeClickDistance={6}
          paneClickDistance={6}
          deleteKeyCode={null}
          selectionKeyCode={null}
          multiSelectionKeyCode={null}
          panOnDrag
          zoomOnPinch
          zoomOnDoubleClick={false}
          minZoom={ZOOM.min}
          maxZoom={ZOOM.max}
          elevateNodesOnSelect={false}
          onlyRenderVisibleElements={false}
          aria-label="Canvas"
        >
          <Background gap={24} />
          <ZoomVariable target={wrapperRef} />
          <PinchAnywhere target={wrapperRef} pinching={pinching} onEnd={pinchEnded} />
        </ReactFlow>
      </NodeActionsContext.Provider>
      {connecting ? (
        <div className="hc-connect-hint" role="status">
          <span>Tap or drop on another element to connect</span>
          <button type="button" className="hc-btn" onClick={() => setConnecting(false)}>
            Cancel
          </button>
        </div>
      ) : null}
      {menuElement ? (
        <div className="hc-sheet" role="menu" aria-label={`Actions for ${menuName}`}>
          <span className="hc-sheet-title">{menuName}</span>
          <button
            type="button"
            role="menuitem"
            className="hc-btn hc-sheet-item"
            onClick={() => {
              host.action('ask_about', menuElement.id);
              setMenuFor(null);
            }}
          >
            Ask about this
          </button>
          <button
            type="button"
            role="menuitem"
            className="hc-btn hc-sheet-item"
            onClick={() => {
              host.action('start_thread', menuElement.id);
              setMenuFor(null);
            }}
          >
            Start a thread from this
          </button>
          <button type="button" role="menuitem" className="hc-btn hc-sheet-item" onClick={() => setMenuFor(null)}>
            Close
          </button>
        </div>
      ) : null}
    </div>
  );
}

export class ReactFlowEngine implements CanvasEngine {
  readonly name = 'reactflow';
  readonly version = __REACT_FLOW_VERSION__;
  readonly editable = true;

  private root: Root | null = null;
  private container: HTMLElement | null = null;
  private model: ViewModel | null = null;
  private instance: ReactFlowInstance<FlowNode, FlowEdge> | null = null;
  private lastHint: { current: Viewport | null } = { current: null };
  private pendingViewport: Viewport | null = null;
  /** A fit that could not be done yet: the view had no size, or no instance. */
  private pendingFit: 'readable' | 'whole' | null = null;
  private resizeWatch: ResizeObserver | null = null;
  private hostRef: EngineHost | null = null;
  private insets: Insets = NO_INSETS;

  setInsets(insets: Insets): void {
    this.insets = insets;
  }

  /** The part of the view the app does not cover, in client coordinates. */
  private visibleRect(): { left: number; top: number; width: number; height: number } | null {
    const rect = this.container?.getBoundingClientRect();
    if (!rect || rect.width === 0 || rect.height === 0) return null;
    const { top, right, bottom, left } = this.insets;
    const width = rect.width - left - right;
    const height = rect.height - top - bottom;
    // Too little left uncovered: use the whole view rather than nothing.
    if (width < 80 || height < 80) return { left: rect.left, top: rect.top, width: rect.width, height: rect.height };
    return { left: rect.left + left, top: rect.top + top, width, height };
  }

  mount(container: HTMLElement, host: EngineHost, input: EngineInput): void {
    this.hostRef = host;
    this.container = container;
    this.model = new ViewModel(input);
    // A WebView can deliver `init` before it has been laid out: the fit
    // asked for then is done as soon as the view has a size.
    if (typeof ResizeObserver !== 'undefined') {
      this.resizeWatch = new ResizeObserver(() => {
        if (this.pendingFit) this.fit(this.pendingFit);
      });
      this.resizeWatch.observe(container);
    }
    this.root = createRoot(container);
    this.root.render(
      <ErrorBoundary onError={() => host.renderError?.()}>
      <ReactFlowProvider>
        <FlowView
          model={this.model}
          host={host}
          lastHint={this.lastHint}
          onInstance={(instance) => {
            this.instance = instance;
            if (instance && this.pendingFit) this.fit(this.pendingFit);
            if (instance && this.pendingViewport) {
              const pending = this.pendingViewport;
              this.pendingViewport = null;
              this.setViewport(pending);
            }
          }}
        />
      </ReactFlowProvider>
      </ErrorBoundary>,
    );
  }

  unmount(): void {
    this.resizeWatch?.disconnect();
    this.resizeWatch = null;
    this.root?.unmount();
    this.root = null;
    this.model = null;
    this.instance = null;
    this.container = null;
  }

  setDocument(document: CanvasDocument, change: DocumentChange): void {
    if (!this.model) return;
    this.model.patchInput({ document }, true);
    if (change.cause === 'init') this.fit('readable');
  }

  setFacts(facts: Facts): void {
    this.model?.patchInput({ facts });
  }

  setImages(images: Record<string, string>): void {
    this.model?.patchInput({ images });
  }

  setMode(mode: Mode): void {
    this.model?.patchInput({ mode });
  }

  setTheme(theme: Theme): void {
    this.model?.patchInput({ theme });
  }

  setSelection(ids: string[]): void {
    this.model?.patchInput({ selection: ids });
  }

  setSelectMore(on: boolean): void {
    this.model?.update({ selectMore: on });
  }

  setViewport(viewport: Viewport): void {
    if (!this.instance) {
      this.pendingViewport = viewport;
      return;
    }
    this.lastHint.current = viewport;
    void this.instance.setViewport(toFlowViewport(viewport), { duration: 0 });
  }

  getViewport(): Viewport {
    return this.instance ? fromFlowViewport(this.instance.getViewport()) : { x: 0, y: 0, zoom: 1 };
  }

  getViewCenter(): { x: number; y: number } {
    if (this.instance && this.container) {
      const rect = this.visibleRect();
      if (rect) {
        return this.instance.screenToFlowPosition({ x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 });
      }
    }
    const bounds = this.model ? boundsOf(this.model.get().input.document) : null;
    return bounds ? centerOf(bounds) : { x: 0, y: 0 };
  }

  fitView(): void {
    this.fit('whole');
  }

  /**
   * `readable` is how a document opens: fitted, but never below half size,
   * so a large canvas opens on its middle with labels that can be read.
   * `whole` is the owner asking to see everything.
   */
  private fit(how: 'readable' | 'whole'): void {
    if (!this.model) return;
    const bounds = boundsOf(this.model.get().input.document);
    const whole = this.container?.getBoundingClientRect();
    const rect = this.visibleRect();
    if (!this.instance || !whole || !rect) {
      this.pendingFit = how;
      return;
    }
    this.pendingFit = null;
    if (!bounds) return;
    const fitted = getViewportForBounds(
      { x: bounds.x, y: bounds.y, width: bounds.w, height: bounds.h },
      rect.width,
      rect.height,
      how === 'whole' ? ZOOM.min : FIT.minZoom,
      FIT.maxZoom,
      FIT.padding,
    );
    // Framed in the uncovered part of the view.
    const viewport = {
      x: fitted.x + (rect.left - whole.left),
      y: fitted.y + (rect.top - whole.top),
      zoom: fitted.zoom,
    };
    // The owner moved the view on purpose: this is not a hint to swallow.
    this.lastHint.current = null;
    void this.instance.setViewport(viewport, { duration: 0 });
    if (how === 'whole') this.hostRef?.viewport(fromFlowViewport(viewport));
  }

  exportPng(maxSide: number): Promise<string> {
    if (!this.model) return Promise.reject(new Error('The canvas is not open'));
    const { document, facts, images, theme } = this.model.get().input;
    return rasterizeDocument(document, facts, images, theme, maxSide);
  }
}
