/**
 * Custom node types. Every string from the document is rendered as a React
 * text child, never as markup.
 */
import { Handle, type NodeProps, NodeResizeControl, Position } from '@xyflow/react';
import { type ReactNode, createContext, useContext } from 'react';
import { cardView, formatReadAt, labelOf } from '../../model/geometry';
import { type ActionName, TONES, type Tone, isKnownKind } from '../../model/types';
import type { FlowNode } from './mapping';

export interface NodeActions {
  resized(id: string): void;
  action(name: ActionName, id: string): void;
  openMenu(id: string): void;
}

export const NodeActionsContext = createContext<NodeActions>({
  resized: () => {},
  action: () => {},
  openMenu: () => {},
});

function toneOf(value: unknown): Tone {
  return TONES.includes(value as Tone) ? (value as Tone) : 'neutral';
}

function Frame({
  props,
  className,
  children,
  minWidth = 60,
  minHeight = 40,
}: {
  props: NodeProps<FlowNode>;
  className: string;
  children: ReactNode;
  minWidth?: number;
  minHeight?: number;
}) {
  const actions = useContext(NodeActionsContext);
  const { id, selected, data } = props;
  const label = labelOf(data.element) || data.element.id;
  return (
    <div className={`hc-node ${className}${selected ? ' is-selected' : ''}`} data-element-id={id}>
      {children}
      {data.editable && selected ? (
        <NodeResizeControl
          className="hc-resize nodrag"
          position="bottom-right"
          minWidth={minWidth}
          minHeight={minHeight}
          onResizeEnd={() => actions.resized(id)}
        >
          <span className="hc-resize-grip" role="img" aria-label={`Resize ${label}`} />
        </NodeResizeControl>
      ) : null}
      <Handle
        type="source"
        position={Position.Right}
        className="hc-handle"
        isConnectable={data.editable}
        aria-label={`Connect from ${label}`}
      />
    </div>
  );
}

export function ShapeNode(props: NodeProps<FlowNode>) {
  const el = props.data.element;
  const shape = el.shape === 'pill' || el.shape === 'diamond' ? el.shape : 'box';
  return (
    <Frame props={props} className={`hc-shape hc-shape-${shape} hc-tone-${toneOf(el.tone)}`}>
      {shape === 'diamond' ? (
        <svg className="hc-diamond" viewBox="0 0 100 100" preserveAspectRatio="none" aria-hidden="true">
          <polygon points="50,1 99,50 50,99 1,50" vectorEffect="non-scaling-stroke" />
        </svg>
      ) : null}
      <span className="hc-label">{labelOf(el)}</span>
    </Frame>
  );
}

export function NoteNode(props: NodeProps<FlowNode>) {
  const el = props.data.element;
  return (
    <Frame props={props} className={`hc-note hc-tone-${toneOf(el.tone)}${el.parent ? ' is-attached' : ''}`}>
      <span className="hc-label">{labelOf(el)}</span>
    </Frame>
  );
}

export function ImageNode(props: NodeProps<FlowNode>) {
  const el = props.data.element;
  const alt = typeof el.alt === 'string' ? el.alt : '';
  const label = labelOf(el);
  return (
    <Frame props={props} className="hc-image">
      {props.data.imageUrl ? (
        <img className="hc-image-img" src={props.data.imageUrl} alt={alt || label || 'Image'} draggable={false} />
      ) : (
        <span className="hc-image-missing">
          <span className="hc-chip">Image not loaded</span>
          <span>{alt || label}</span>
        </span>
      )}
      {label ? <span className="hc-image-caption">{label}</span> : null}
    </Frame>
  );
}

export function GroupNode(props: NodeProps<FlowNode>) {
  return (
    <Frame props={props} className="hc-group" minWidth={120} minHeight={80}>
      <span className="hc-group-label">{labelOf(props.data.element)}</span>
    </Frame>
  );
}

export function CardNode(props: NodeProps<FlowNode>) {
  const actions = useContext(NodeActionsContext);
  const el = props.data.element;
  const facts = props.data.fact ? { [el.id]: props.data.fact } : {};
  const view = cardView(el, facts);
  const name = view.title || el.id;
  const refKind = el.ref && typeof el.ref.kind === 'string' ? el.ref.kind : 'item';
  return (
    <Frame
      props={props}
      className={`hc-card hc-status-${view.status}${view.stale ? ' is-stale' : ''}`}
      minWidth={200}
      minHeight={150}
    >
      <span className="hc-card-body">
      <span className="hc-card-head">
        <span className="hc-card-kind">{refKind}</span>
        {view.stale ? (
          <span className="hc-chip hc-chip-stale" data-testid="stale-chip">
            Stale
          </span>
        ) : null}
        <span className={`hc-chip hc-chip-status${view.stale ? ' is-muted' : ''}`}>
          {view.stale && view.hasFacts ? `last: ${view.status}` : view.hasFacts ? view.status : 'no reading'}
        </span>
      </span>
      <span className="hc-card-title">{view.title}</span>
      {view.detail ? <span className="hc-card-detail">{view.detail}</span> : null}
      {view.progress !== null ? (
        <progress className="hc-card-progress" value={view.progress} max={1} aria-label={`Progress of ${name}`} />
      ) : null}
      <span className="hc-card-foot">
        <span className="hc-card-time">
          {view.readAt ? `as of ${formatReadAt(view.readAt)}` : 'never read'}
        </span>
        <span className="hc-card-actions nodrag nopan">
          <button type="button" className="hc-btn" aria-label={`Open ${name}`} onClick={() => actions.action('open_ref', el.id)}>
            Open
          </button>
          <button
            type="button"
            className="hc-btn"
            aria-label={`More actions for ${name}`}
            aria-haspopup="menu"
            onClick={() => actions.openMenu(el.id)}
          >
            More
          </button>
        </span>
      </span>
      </span>
    </Frame>
  );
}

export function PlaceholderNode(props: NodeProps<FlowNode>) {
  const el = props.data.element;
  return (
    <Frame props={props} className="hc-placeholder">
      <span className="hc-chip">{isKnownKind(el.kind) ? el.kind : `unknown: ${el.kind}`}</span>
      <span className="hc-label">{labelOf(el)}</span>
    </Frame>
  );
}
