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
  useViewport,
} from '@xyflow/react';
import { useCallback, useEffect, useMemo, useRef, useState, useSyncExternalStore } from 'react';
import { type Root, createRoot } from 'react-dom/client';
import { rasterizeDocument } from '../../export/raster';
import { boundsOf, centerOf, labelOf } from '../../model/geometry';
import { own } from '../../model/safe';
import type { CanvasDocument, Facts, Mode, Theme, Viewport } from '../../model/types';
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

  const reportMove = useCallback(
    (_event: unknown, flowViewport: { x: number; y: number; zoom: number }) => {
      const viewport = fromFlowViewport(flowViewport);
      const hint = lastHint.current;
      if (hint && Math.abs(hint.x - viewport.x) < 0.5 && Math.abs(hint.y - viewport.y) < 0.5 && Math.abs(hint.zoom - viewport.zoom) < 0.002) {
        return;
      }
      lastHint.current = null;
      host.viewport(viewport);
    },
    [host, lastHint],
  );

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
          minZoom={0.2}
          maxZoom={3}
          elevateNodesOnSelect={false}
          onlyRenderVisibleElements={false}
          aria-label="Canvas"
        >
          <Background gap={24} />
          <ZoomVariable target={wrapperRef} />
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
  private pendingFit = false;

  mount(container: HTMLElement, host: EngineHost, input: EngineInput): void {
    this.container = container;
    this.model = new ViewModel(input);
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
            if (instance && this.pendingFit) this.fitView();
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
    this.root?.unmount();
    this.root = null;
    this.model = null;
    this.instance = null;
    this.container = null;
  }

  setDocument(document: CanvasDocument, change: DocumentChange): void {
    if (!this.model) return;
    this.model.patchInput({ document }, true);
    if (change.cause === 'init') this.fitView();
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
      const rect = this.container.getBoundingClientRect();
      if (rect.width > 0 && rect.height > 0) {
        return this.instance.screenToFlowPosition({ x: rect.left + rect.width / 2, y: rect.top + rect.height / 2 });
      }
    }
    const bounds = this.model ? boundsOf(this.model.get().input.document) : null;
    return bounds ? centerOf(bounds) : { x: 0, y: 0 };
  }

  fitView(): void {
    if (!this.model) return;
    const bounds = boundsOf(this.model.get().input.document);
    const rect = this.container?.getBoundingClientRect();
    if (!this.instance || !rect || rect.width === 0 || rect.height === 0) {
      this.pendingFit = true;
      return;
    }
    this.pendingFit = false;
    if (!bounds) return;
    const viewport = getViewportForBounds(
      { x: bounds.x, y: bounds.y, width: bounds.w, height: bounds.h },
      rect.width,
      rect.height,
      FIT.minZoom,
      FIT.maxZoom,
      FIT.padding,
    );
    void this.instance.setViewport(viewport, { duration: 0 });
  }

  exportPng(maxSide: number): Promise<string> {
    if (!this.model) return Promise.reject(new Error('The canvas is not open'));
    const { document, facts, images, theme } = this.model.get().input;
    return rasterizeDocument(document, facts, images, theme, maxSide);
  }
}
