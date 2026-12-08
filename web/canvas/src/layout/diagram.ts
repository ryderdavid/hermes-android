/**
 * Lays out a diagram the app converted into canvas elements (openspec
 * `hermes-catalog-v1-1` C3-D8): once, with dagre, the first time the page
 * holds it in edit mode.
 *
 * Each converted node and group carries `data.hermes_layout`, the flow's
 * direction (`down` or `right`). The result is ordinary geometry, and the
 * mark is removed in the same operations, so the layout never runs again
 * and whatever the owner moves afterwards stays where they put it.
 * Elements without the mark are never touched.
 */
import { Graph, layout } from '@dagrejs/dagre';
import { boxOf } from '../model/geometry';
import { own } from '../model/safe';
import type { CanvasDocument, CanvasElement, DocOp, JsonObject } from '../model/types';

/** The `data` key that marks an element as waiting for its first layout. */
export const LAYOUT_MARK = 'hermes_layout';

/** Gaps between nodes in a layer and between layers, in canvas units. */
const NODE_GAP = 32;
const LAYER_GAP = 72;

type Direction = 'down' | 'right';

function directionOf(el: CanvasElement): Direction | null {
  const value = el.data ? own(el.data, LAYOUT_MARK) : undefined;
  return value === 'down' || value === 'right' ? value : null;
}

/** Whether `doc` has elements waiting for their first layout. */
export function hasPendingLayout(doc: CanvasDocument): boolean {
  return doc.elements.some((el) => el.kind !== 'edge' && directionOf(el) !== null);
}

/** `data` without the mark: `null` (removed) when nothing else was in it. */
function dataWithoutMark(data: JsonObject): JsonObject | null {
  const rest: JsonObject = {};
  for (const key of Object.keys(data)) {
    if (key !== LAYOUT_MARK) rest[key] = data[key] as JsonObject[string];
  }
  return Object.keys(rest).length > 0 ? rest : null;
}

/** Geometry is rounded to 0.1 canvas units, as the owner's own moves are. */
const round = (value: number): number => Math.round(value * 10) / 10;

/**
 * The `update` operations that place every marked element, or none when
 * nothing is marked. Edges between marked nodes shape the layout; a node
 * whose `parent` is a marked group is laid out inside it, and the group
 * gets the box around its members.
 */
export function layoutOps(doc: CanvasDocument): DocOp[] {
  const pending = doc.elements.filter((el) => el.kind !== 'edge' && directionOf(el) !== null);
  const first = pending[0];
  if (!first) return [];
  const ids = new Set(pending.map((el) => el.id));
  const groupIds = new Set(pending.filter((el) => el.kind === 'group').map((el) => el.id));
  const children = pending.filter((el) => el.kind !== 'group' && el.parent !== undefined && groupIds.has(el.parent));
  // A group with members is a cluster: dagre sizes it around them. One with
  // none is laid out like a node of its own size.
  const clusters = new Set(children.map((el) => el.parent as string));

  const graph = new Graph({ compound: true, multigraph: true });
  graph.setGraph({
    rankdir: directionOf(first) === 'right' ? 'LR' : 'TB',
    nodesep: NODE_GAP,
    ranksep: LAYER_GAP,
    marginx: 0,
    marginy: 0,
  });
  graph.setDefaultEdgeLabel(() => ({}));
  for (const el of pending) {
    if (clusters.has(el.id)) {
      graph.setNode(el.id, {});
    } else {
      const box = boxOf(el);
      graph.setNode(el.id, { width: box.w, height: box.h });
    }
  }
  for (const child of children) graph.setParent(child.id, child.parent as string);
  for (const edge of doc.elements) {
    if (edge.kind !== 'edge' || typeof edge.source !== 'string' || typeof edge.target !== 'string') continue;
    // dagre takes no edge to a cluster; the members' own edges place it.
    if (!ids.has(edge.source) || !ids.has(edge.target)) continue;
    if (clusters.has(edge.source) || clusters.has(edge.target)) continue;
    graph.setEdge(edge.source, edge.target, {}, edge.id);
  }
  layout(graph);

  const ops: DocOp[] = [];
  for (const el of pending) {
    const placed = graph.node(el.id);
    if (!placed || typeof placed.x !== 'number' || typeof placed.y !== 'number') continue;
    const box = boxOf(el);
    const w = clusters.has(el.id) && typeof placed.width === 'number' ? placed.width : box.w;
    const h = clusters.has(el.id) && typeof placed.height === 'number' ? placed.height : box.h;
    const patch: Record<string, unknown> = {
      x: round(placed.x - w / 2),
      y: round(placed.y - h / 2),
      data: el.data ? dataWithoutMark(el.data) : null,
    };
    if (clusters.has(el.id)) {
      patch.w = round(w);
      patch.h = round(h);
    }
    ops.push({ op: 'update', id: el.id, patch });
  }
  return ops;
}
