/**
 * Types for the canvas contract (see ../../CONTRACT.md). Nothing in this
 * file may name a canvas engine.
 */

export type JsonValue =
  | string
  | number
  | boolean
  | null
  | JsonValue[]
  | { [key: string]: JsonValue };
export type JsonObject = { [key: string]: JsonValue };

export const KNOWN_KINDS = ['node', 'note', 'image', 'group', 'card', 'edge'] as const;
export type KnownKind = (typeof KNOWN_KINDS)[number];

export type Tone = 'neutral' | 'ok' | 'warn' | 'bad' | 'info';
export const TONES: readonly Tone[] = ['neutral', 'ok', 'warn', 'bad', 'info'];
export type Shape = 'box' | 'pill' | 'diamond';
export const SHAPES: readonly Shape[] = ['box', 'pill', 'diamond'];

/**
 * An element as stored. It is an open record: unknown fields and unknown
 * kinds are legal and must be kept exactly as they arrived.
 */
export interface CanvasElement {
  id: string;
  kind: string;
  label?: string;
  data?: JsonObject;
  x?: number;
  y?: number;
  w?: number;
  h?: number;
  parent?: string;
  tone?: string;
  shape?: string;
  image_id?: string;
  alt?: string;
  ref?: { kind: string; id: string };
  source?: string;
  target?: string;
  directed?: boolean;
  [field: string]: unknown;
}

export interface EngineData {
  engine: string;
  version: string;
  data: JsonObject;
  [field: string]: unknown;
}

export interface CanvasDocument {
  schema: number;
  elements: CanvasElement[];
  engine_data?: EngineData | Record<string, unknown>;
  [field: string]: unknown;
}

export type FactStatus = 'running' | 'waiting' | 'done' | 'failed' | 'open' | 'closed' | 'unknown';
export const FACT_STATUSES: readonly FactStatus[] = [
  'running',
  'waiting',
  'done',
  'failed',
  'open',
  'closed',
  'unknown',
];

export interface Fact {
  title?: string;
  status?: string;
  detail?: string;
  progress?: number;
  read_at?: string;
  stale?: boolean;
  [field: string]: unknown;
}
export type Facts = Record<string, Fact>;

export type CreateOp = { op: 'create'; element: CanvasElement };
export type UpdateOp = { op: 'update'; id: string; patch: Record<string, unknown> };
export type DeleteOp = { op: 'delete'; id: string };
export type ConnectOp = {
  op: 'connect';
  id: string;
  source: string;
  target: string;
  label?: string;
  directed?: boolean;
};
/**
 * Replaces the document's `engine_data` whole; `null` removes it. Only the
 * engine that owns the block sends it.
 */
export type SetEngineDataOp = { op: 'set_engine_data'; engine_data: Record<string, unknown> | null };
/** Operations that change the document. */
export type DocOp = CreateOp | UpdateOp | DeleteOp | ConnectOp | SetEngineDataOp;

export type SelectHint = { op: 'select'; ids: string[] };
export type ViewportHint = { op: 'set_viewport'; x: number; y: number; zoom: number };
/** Transient hints: no revision, never stored. */
export type HintOp = SelectHint | ViewportHint;
export type AnyOp = DocOp | HintOp;

export function isHintOp(op: AnyOp): op is HintOp {
  return op.op === 'select' || op.op === 'set_viewport';
}

export type Mode = 'edit' | 'read';

/**
 * The viewport in canvas terms: (x, y) is the canvas point shown at the
 * top-left corner of the view, zoom is screen pixels per canvas unit.
 */
export interface Viewport {
  x: number;
  y: number;
  zoom: number;
}

export const THEME_COLOR_KEYS = [
  'surface',
  'surface_container',
  'on_surface',
  'on_surface_variant',
  'outline',
  'primary',
  'on_primary',
  'ok',
  'warn',
  'bad',
  'info',
  // Tonal surfaces for the floating toolbars (optional; older apps omit
  // them and the page falls back to the colours above).
  'surface_container_high',
  'primary_container',
  'on_primary_container',
  'secondary_container',
  'on_secondary_container',
] as const;
export type ThemeColorKey = (typeof THEME_COLOR_KEYS)[number];

/** What the app's own chrome and chat drawer cover of the page, in CSS px. */
export interface Insets {
  top: number;
  right: number;
  bottom: number;
  left: number;
}

export const NO_INSETS: Insets = { top: 0, right: 0, bottom: 0, left: 0 };

export interface Theme {
  dark: boolean;
  text_scale: number;
  reduce_motion: boolean;
  colors: Partial<Record<ThemeColorKey, string>>;
}

export type ActionName = 'open_ref' | 'start_thread' | 'ask_about';

export function isEdge(el: CanvasElement): boolean {
  return el.kind === 'edge';
}

export function isKnownKind(kind: string): kind is KnownKind {
  return (KNOWN_KINDS as readonly string[]).includes(kind);
}
