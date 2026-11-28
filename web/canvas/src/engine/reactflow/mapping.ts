/**
 * Contract document to React Flow nodes and edges, and back to contract
 * operations. This is the only place where the two vocabularies meet.
 * Nothing React Flow produces is ever written into the document: the
 * document changes only through the operations built here.
 */
import { type Edge, MarkerType, type Node } from '@xyflow/react';
import { boxOf, labelOf } from '../../model/geometry';
import {
  type CanvasDocument,
  type CanvasElement,
  type DocOp,
  type Fact,
  type Facts,
  type Mode,
  isKnownKind,
} from '../../model/types';

export interface FlowNodeData extends Record<string, unknown> {
  element: CanvasElement;
  fact: Fact | undefined;
  imageUrl: string | undefined;
  editable: boolean;
}
export type FlowNode = Node<FlowNodeData>;
export type FlowEdge = Edge<{ element: CanvasElement }>;

export const NODE_TYPE_FOR_KIND: Record<string, string> = {
  node: 'hermes_node',
  note: 'hermes_note',
  image: 'hermes_image',
  group: 'hermes_group',
  card: 'hermes_card',
};
export const PLACEHOLDER_TYPE = 'hermes_placeholder';
export const EDGE_TYPE = 'hermes_edge';

export function nodeTypeFor(kind: string): string {
  return (isKnownKind(kind) && NODE_TYPE_FOR_KIND[kind]) || PLACEHOLDER_TYPE;
}

function layerOf(el: CanvasElement, byId: Map<string, CanvasElement>): number {
  if (el.kind === 'group') return 0;
  if (el.kind === 'image') return 1;
  if (el.kind === 'note' && typeof el.parent === 'string' && byId.get(el.parent)?.kind === 'image') return 3;
  return 2;
}

export interface FlowInput {
  document: CanvasDocument;
  facts: Facts;
  images: Record<string, string>;
  mode: Mode;
  selection: readonly string[];
}

function own<T>(map: Record<string, T>, key: string): T | undefined {
  return Object.prototype.hasOwnProperty.call(map, key) ? map[key] : undefined;
}

/**
 * Builds the React Flow view of a document. `previous` nodes are reused
 * when nothing about them changed, so React Flow keeps what it measured.
 */
export function toFlow(input: FlowInput, previous: readonly FlowNode[] = []): { nodes: FlowNode[]; edges: FlowEdge[] } {
  const { document: doc, facts, images, mode } = input;
  const selected = new Set(input.selection);
  const byId = new Map(doc.elements.map((el) => [el.id, el] as const));
  const before = new Map(previous.map((n) => [n.id, n] as const));
  const editable = mode === 'edit';

  const nodes: FlowNode[] = [];
  const edges: FlowEdge[] = [];
  for (const el of doc.elements) {
    if (el.kind === 'edge') {
      const source = typeof el.source === 'string' ? byId.get(el.source) : undefined;
      const target = typeof el.target === 'string' ? byId.get(el.target) : undefined;
      // An edge whose ends cannot be drawn stays in the document, undrawn.
      if (!source || !target || source.kind === 'edge' || target.kind === 'edge') continue;
      const edge: FlowEdge = {
        id: el.id,
        type: EDGE_TYPE,
        source: source.id,
        target: target.id,
        label: labelOf(el),
        selected: selected.has(el.id),
        data: { element: el },
        interactionWidth: 44,
        ariaLabel: `Connection ${labelOf(el) || el.id}`,
      };
      if (el.directed !== false) edge.markerEnd = { type: MarkerType.ArrowClosed, width: 18, height: 18 };
      edges.push(edge);
      continue;
    }
    const box = boxOf(el);
    const fact = el.kind === 'card' ? own(facts, el.id) : undefined;
    const imageUrl = el.kind === 'image' && typeof el.image_id === 'string' ? own(images, el.image_id) : undefined;
    const isSelected = selected.has(el.id);
    const old = before.get(el.id);
    if (
      old &&
      old.data.element === el &&
      old.data.fact === fact &&
      old.data.imageUrl === imageUrl &&
      old.data.editable === editable &&
      old.selected === isSelected &&
      old.position.x === box.x &&
      old.position.y === box.y &&
      old.width === box.w &&
      old.height === box.h
    ) {
      nodes.push(old);
      continue;
    }
    const node: FlowNode = {
      id: el.id,
      type: nodeTypeFor(el.kind),
      position: { x: box.x, y: box.y },
      width: box.w,
      height: box.h,
      zIndex: layerOf(el, byId),
      selected: isSelected,
      draggable: editable,
      connectable: editable,
      data: { element: el, fact, imageUrl, editable },
      ariaLabel: `${isKnownKind(el.kind) ? el.kind : `unknown ${el.kind}`} ${labelOf(el) || el.id}`,
    };
    if (old?.measured) node.measured = old.measured;
    nodes.push(node);
  }
  return { nodes, edges };
}

/** Elements whose `parent` chain leads to `rootId`, nearest first. */
export function descendantsOf(doc: CanvasDocument, rootId: string): string[] {
  const out: string[] = [];
  const seen = new Set<string>([rootId]);
  let frontier = [rootId];
  while (frontier.length > 0) {
    const next: string[] = [];
    for (const el of doc.elements) {
      if (typeof el.parent === 'string' && frontier.includes(el.parent) && !seen.has(el.id)) {
        seen.add(el.id);
        out.push(el.id);
        next.push(el.id);
      }
    }
    frontier = next;
  }
  return out;
}

function round(value: number): number {
  return Math.round(value * 10) / 10;
}

/**
 * The container an element sits in after a move: a note may attach to an
 * image or sit in a group, everything else may sit in a group. A group is
 * never re-parented by dragging.
 */
export function containerAt(
  doc: CanvasDocument,
  el: CanvasElement,
  center: { x: number; y: number },
  geometry: (other: CanvasElement) => { x: number; y: number; w: number; h: number },
): string | null {
  if (el.kind === 'group') return typeof el.parent === 'string' ? el.parent : null;
  const blocked = new Set([el.id, ...descendantsOf(doc, el.id)]);
  let best: { id: string; area: number } | null = null;
  for (const other of doc.elements) {
    if (blocked.has(other.id)) continue;
    const allowed = other.kind === 'group' || (el.kind === 'note' && other.kind === 'image');
    if (!allowed) continue;
    const b = geometry(other);
    if (center.x < b.x || center.x > b.x + b.w || center.y < b.y || center.y > b.y + b.h) continue;
    const area = b.w * b.h;
    if (!best || area < best.area) best = { id: other.id, area };
  }
  return best ? best.id : null;
}

/**
 * One `update` per element whose drawn position or size differs from the
 * document. `reparent` lists the ids the owner actually dragged: only
 * those may change `parent`.
 */
export function geometryOps(doc: CanvasDocument, nodes: readonly FlowNode[], reparent: readonly string[] = []): DocOp[] {
  const byId = new Map(doc.elements.map((el) => [el.id, el] as const));
  const drawn = new Map(nodes.map((n) => [n.id, n] as const));
  const geometry = (other: CanvasElement) => {
    const n = drawn.get(other.id);
    const b = boxOf(other);
    return n ? { x: n.position.x, y: n.position.y, w: n.width ?? b.w, h: n.height ?? b.h } : b;
  };
  const ops: DocOp[] = [];
  for (const node of nodes) {
    const el = byId.get(node.id);
    if (!el) continue;
    const box = boxOf(el);
    const patch: Record<string, unknown> = {};
    const x = round(node.position.x);
    const y = round(node.position.y);
    const w = round(node.width ?? box.w);
    const h = round(node.height ?? box.h);
    // Compare the raw values first: an untouched element is never rounded.
    if (node.position.x !== box.x && x !== box.x) patch.x = x;
    if (node.position.y !== box.y && y !== box.y) patch.y = y;
    if (node.width !== undefined && node.width !== box.w && w !== box.w) patch.w = w;
    if (node.height !== undefined && node.height !== box.h && h !== box.h) patch.h = h;
    if (reparent.includes(node.id)) {
      const current = typeof el.parent === 'string' ? el.parent : null;
      const currentEl = current ? byId.get(current) : undefined;
      // A parent this page does not understand is left alone.
      const understood = current === null || currentEl?.kind === 'group' || currentEl?.kind === 'image';
      if (understood) {
        const target = containerAt(doc, el, { x: x + w / 2, y: y + h / 2 }, geometry);
        if (target !== current) patch.parent = target;
      }
    }
    if (Object.keys(patch).length > 0) ops.push({ op: 'update', id: node.id, patch });
  }
  return ops;
}

/** Contract viewport (canvas point at the top-left) to React Flow's and back. */
export function toFlowViewport(v: { x: number; y: number; zoom: number }): { x: number; y: number; zoom: number } {
  return { x: -v.x * v.zoom, y: -v.y * v.zoom, zoom: v.zoom };
}
export function fromFlowViewport(v: { x: number; y: number; zoom: number }): { x: number; y: number; zoom: number } {
  const zoom = v.zoom || 1;
  return { x: round(-v.x / zoom), y: round(-v.y / zoom), zoom: Math.round(zoom * 1000) / 1000 };
}
