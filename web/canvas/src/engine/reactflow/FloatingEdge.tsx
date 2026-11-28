import { BaseEdge, type EdgeProps, getStraightPath, useInternalNode } from '@xyflow/react';
import { borderPoint, centerOf } from '../../model/geometry';
import type { FlowEdge } from './mapping';

/**
 * A straight edge between the borders of two elements. The contract's
 * edges carry no geometry, so the path is worked out from the two boxes.
 */
export function FloatingEdge({ id, source, target, label, markerEnd, selected, interactionWidth }: EdgeProps<FlowEdge>) {
  const from = useInternalNode(source);
  const to = useInternalNode(target);
  if (!from || !to) return null;
  const a = {
    x: from.internals.positionAbsolute.x,
    y: from.internals.positionAbsolute.y,
    w: from.measured.width ?? from.width ?? 0,
    h: from.measured.height ?? from.height ?? 0,
  };
  const b = {
    x: to.internals.positionAbsolute.x,
    y: to.internals.positionAbsolute.y,
    w: to.measured.width ?? to.width ?? 0,
    h: to.measured.height ?? to.height ?? 0,
  };
  const start = borderPoint(a, centerOf(b));
  const end = borderPoint(b, centerOf(a));
  const [path, labelX, labelY] = getStraightPath({
    sourceX: start.x,
    sourceY: start.y,
    targetX: end.x,
    targetY: end.y,
  });
  return (
    <BaseEdge
      id={id}
      path={path}
      labelX={labelX}
      labelY={labelY}
      label={label}
      markerEnd={markerEnd}
      interactionWidth={interactionWidth ?? 44}
      className={selected ? 'hc-edge is-selected' : 'hc-edge'}
    />
  );
}
