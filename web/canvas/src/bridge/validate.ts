/**
 * Hand-written shape checks for every message the app may send. A message
 * is used only after it has passed here. Nothing is coerced except the
 * theme's numeric range; a message that does not fit is refused whole.
 *
 * The limits of CONTRACT.md section 1 are applied here to what arrives
 * (element count, label length, `data` bytes, document bytes, operations
 * per batch) and not only to the owner's edits. An object with a key named
 * `__proto__`, `constructor` or `prototype`, at any depth, and anything
 * nested deeper than LIMITS.nesting_depth, is refused too.
 */
import { ID_PATTERN, LIMITS, byteLength, isAllowedImageDataUrl, jsonBytes } from '../model/limits';
import { isSafeKey, jsonProblem } from '../model/safe';
import type {
  AnyOp,
  CanvasDocument,
  CanvasElement,
  Fact,
  Facts,
  Mode,
  Theme,
  ThemeColorKey,
  Viewport,
} from '../model/types';
import { THEME_COLOR_KEYS } from '../model/types';
import type { InboundMessage, RefOption } from './messages';

export type Validated<T> = { ok: true; value: T } | { ok: false; problem: string };

const fail = (problem: string): { ok: false; problem: string } => ({ ok: false, problem });
const pass = <T>(value: T): { ok: true; value: T } => ({ ok: true, value });

type Rec = Record<string, unknown>;

function isRecord(value: unknown): value is Rec {
  return typeof value === 'object' && value !== null && !Array.isArray(value);
}

function isFiniteNumber(value: unknown): value is number {
  return typeof value === 'number' && Number.isFinite(value);
}

function isRevision(value: unknown): value is number {
  return typeof value === 'number' && Number.isInteger(value) && value >= 0;
}

function isStringArray(value: unknown, max: number): value is string[] {
  return Array.isArray(value) && value.length <= max && value.every((v) => typeof v === 'string');
}

/** The label and `data` limits, for an element or for a patch that sets them. */
function fieldLimitProblem(value: Rec): string | null {
  if (typeof value.label === 'string' && [...value.label].length > LIMITS.label_chars) {
    return `label is over ${LIMITS.label_chars} characters`;
  }
  if (isRecord(value.data) && jsonBytes(value.data) > LIMITS.data_bytes) {
    return `data is over ${LIMITS.data_bytes} bytes`;
  }
  return null;
}

export function validateElement(value: unknown): Validated<CanvasElement> {
  if (!isRecord(value)) return fail('element is not an object');
  if (typeof value.id !== 'string' || !ID_PATTERN.test(value.id)) return fail('element id is not valid');
  if (typeof value.kind !== 'string' || value.kind === '') return fail('element kind is missing');
  if (value.label !== undefined && typeof value.label !== 'string') return fail('element label is not a string');
  if (value.data !== undefined && !isRecord(value.data)) return fail('element data is not an object');
  const unsafe = jsonProblem(value);
  if (unsafe) return fail(`element ${unsafe}`);
  const over = fieldLimitProblem(value);
  if (over) return fail(`element ${over}`);
  for (const key of ['x', 'y', 'w', 'h']) {
    if (value[key] !== undefined && !isFiniteNumber(value[key])) return fail(`element ${key} is not a number`);
  }
  if (value.parent !== undefined && typeof value.parent !== 'string') return fail('element parent is not a string');
  if (value.kind === 'edge') {
    if (typeof value.source !== 'string' || typeof value.target !== 'string') {
      return fail('edge needs source and target');
    }
    if (value.directed !== undefined && typeof value.directed !== 'boolean') return fail('edge directed is not a boolean');
  }
  if (value.kind === 'card' && value.ref !== undefined) {
    if (!isRecord(value.ref) || typeof value.ref.kind !== 'string' || typeof value.ref.id !== 'string') {
      return fail('card ref is not valid');
    }
  }
  if (value.kind === 'image') {
    if (value.image_id !== undefined && typeof value.image_id !== 'string') return fail('image_id is not a string');
    if (value.alt !== undefined && typeof value.alt !== 'string') return fail('alt is not a string');
  }
  return pass(value as CanvasElement);
}

export function validateDocument(value: unknown): Validated<CanvasDocument> {
  if (!isRecord(value)) return fail('document is not an object');
  if (value.schema !== 1) return fail('document schema is not 1');
  if (!Array.isArray(value.elements)) return fail('document elements is not an array');
  if (value.elements.length > LIMITS.elements) return fail('document has too many elements');
  const seen = new Set<string>();
  for (const el of value.elements) {
    const checked = validateElement(el);
    if (!checked.ok) return checked;
    if (seen.has(checked.value.id)) return fail(`duplicate element id "${checked.value.id}"`);
    seen.add(checked.value.id);
  }
  if (value.engine_data !== undefined && !isRecord(value.engine_data)) return fail('engine_data is not an object');
  // Elements were checked one by one above; this covers everything else.
  for (const key of Object.keys(value)) {
    if (!isSafeKey(key)) return fail(`document has the key "${key}", which is not accepted`);
    if (key === 'elements') continue;
    const unsafe = jsonProblem(value[key]);
    if (unsafe) return fail(`document ${key} ${unsafe}`);
  }
  if (byteLength(JSON.stringify(value)) > LIMITS.document_bytes) return fail('document is over the size limit');
  return pass(value as CanvasDocument);
}

function validateFact(value: unknown): Validated<Fact> {
  if (!isRecord(value)) return fail('fact is not an object');
  const unsafe = jsonProblem(value);
  if (unsafe) return fail(`fact ${unsafe}`);
  for (const key of ['title', 'status', 'detail', 'read_at']) {
    if (value[key] !== undefined && typeof value[key] !== 'string') return fail(`fact ${key} is not a string`);
  }
  if (value.progress !== undefined && !isFiniteNumber(value.progress)) return fail('fact progress is not a number');
  if (value.stale !== undefined && typeof value.stale !== 'boolean') return fail('fact stale is not a boolean');
  return pass(value as Fact);
}

export function validateFacts(value: unknown): Validated<Facts> {
  if (!isRecord(value)) return fail('facts is not an object');
  const out: Facts = {};
  for (const [id, fact] of Object.entries(value)) {
    if (!isSafeKey(id)) return fail('facts has an unsafe key');
    const checked = validateFact(fact);
    if (!checked.ok) return checked;
    out[id] = checked.value;
  }
  return pass(out);
}

function validateMode(value: unknown): Validated<Mode> {
  return value === 'edit' || value === 'read' ? pass(value) : fail('mode is not edit or read');
}

const HEX_COLOR = /^#(?:[0-9a-fA-F]{3}|[0-9a-fA-F]{4}|[0-9a-fA-F]{6}|[0-9a-fA-F]{8})$/;

export function validateTheme(value: unknown): Validated<Theme> {
  if (!isRecord(value)) return fail('theme is not an object');
  if (typeof value.dark !== 'boolean') return fail('theme dark is not a boolean');
  if (!isFiniteNumber(value.text_scale)) return fail('theme text_scale is not a number');
  if (typeof value.reduce_motion !== 'boolean') return fail('theme reduce_motion is not a boolean');
  if (!isRecord(value.colors)) return fail('theme colors is not an object');
  const colors: Partial<Record<ThemeColorKey, string>> = {};
  for (const key of THEME_COLOR_KEYS) {
    const color = value.colors[key];
    if (color === undefined) continue;
    if (typeof color !== 'string' || !HEX_COLOR.test(color)) return fail(`theme color ${key} is not a hex colour`);
    colors[key] = color;
  }
  return pass({
    dark: value.dark,
    text_scale: Math.min(3, Math.max(0.5, value.text_scale)),
    reduce_motion: value.reduce_motion,
    colors,
  });
}

function validateImages(value: unknown): Validated<Record<string, string>> {
  if (!isRecord(value)) return fail('images is not an object');
  const out: Record<string, string> = {};
  for (const [id, url] of Object.entries(value)) {
    if (!isSafeKey(id)) return fail('images has an unsafe key');
    if (!isAllowedImageDataUrl(url)) return fail(`image "${id}" is not an allowed data URL`);
    out[id] = url;
  }
  return pass(out);
}

function validateViewport(value: unknown): Validated<Viewport> {
  if (!isRecord(value)) return fail('viewport is not an object');
  if (!isFiniteNumber(value.x) || !isFiniteNumber(value.y)) return fail('viewport x or y is not a number');
  if (!isFiniteNumber(value.zoom) || value.zoom <= 0) return fail('viewport zoom is not a positive number');
  return pass({ x: value.x, y: value.y, zoom: value.zoom });
}

export function validateOp(value: unknown): Validated<AnyOp> {
  if (!isRecord(value)) return fail('operation is not an object');
  switch (value.op) {
    case 'create': {
      const el = validateElement(value.element);
      if (!el.ok) return el;
      return pass({ op: 'create', element: el.value });
    }
    case 'update': {
      if (typeof value.id !== 'string') return fail('update id is not a string');
      if (!isRecord(value.patch)) return fail('update patch is not an object');
      if (Object.hasOwn(value.patch, 'id') || Object.hasOwn(value.patch, 'kind')) {
        return fail('a patch cannot change id or kind');
      }
      const unsafe = jsonProblem(value.patch);
      if (unsafe) return fail(`update patch ${unsafe}`);
      if (value.patch.label !== undefined && value.patch.label !== null && typeof value.patch.label !== 'string') {
        return fail('update label is not a string');
      }
      if (value.patch.data !== undefined && value.patch.data !== null && !isRecord(value.patch.data)) {
        return fail('update data is not an object');
      }
      const over = fieldLimitProblem(value.patch);
      if (over) return fail(`update ${over}`);
      return pass({ op: 'update', id: value.id, patch: value.patch });
    }
    case 'delete': {
      if (typeof value.id !== 'string') return fail('delete id is not a string');
      return pass({ op: 'delete', id: value.id });
    }
    case 'connect': {
      if (typeof value.id !== 'string' || !ID_PATTERN.test(value.id)) return fail('connect id is not valid');
      if (typeof value.source !== 'string' || typeof value.target !== 'string') {
        return fail('connect needs source and target');
      }
      if (value.label !== undefined && typeof value.label !== 'string') return fail('connect label is not a string');
      const over = fieldLimitProblem(value);
      if (over) return fail(`connect ${over}`);
      if (value.directed !== undefined && typeof value.directed !== 'boolean') {
        return fail('connect directed is not a boolean');
      }
      const op: AnyOp = { op: 'connect', id: value.id, source: value.source, target: value.target };
      if (value.label !== undefined) op.label = value.label;
      if (value.directed !== undefined) op.directed = value.directed;
      return pass(op);
    }
    case 'set_engine_data': {
      const data = value.engine_data;
      if (data !== null && !isRecord(data)) return fail('engine_data is not an object or null');
      const unsafe = jsonProblem(data);
      if (unsafe) return fail(`engine_data ${unsafe}`);
      if (data !== null && jsonBytes(data) > LIMITS.document_bytes) return fail('engine_data is over the size limit');
      return pass({ op: 'set_engine_data', engine_data: data });
    }
    case 'select': {
      if (!isStringArray(value.ids, LIMITS.elements)) return fail('select ids is not a list of strings');
      return pass({ op: 'select', ids: value.ids });
    }
    case 'set_viewport': {
      const vp = validateViewport(value);
      if (!vp.ok) return vp;
      return pass({ op: 'set_viewport', ...vp.value });
    }
    default:
      return fail('unknown operation');
  }
}

function validateOps(value: unknown): Validated<AnyOp[]> {
  if (!Array.isArray(value)) return fail('ops is not an array');
  if (value.length > LIMITS.ops_per_batch) return fail('too many operations in one batch');
  const out: AnyOp[] = [];
  for (const raw of value) {
    const op = validateOp(raw);
    if (!op.ok) return op;
    out.push(op.value);
  }
  return pass(out);
}

export const INBOUND_TYPES = [
  'init',
  'apply',
  'ack',
  'reject',
  'facts',
  'hint',
  'set_mode',
  'theme',
  'image',
  'export_request',
  'ref_options',
  'insets',
  'back',
] as const;

/** Validates the body of a message whose envelope has already been checked. */
export function validateInbound(msg: Record<string, unknown>): Validated<InboundMessage> {
  switch (msg.type) {
    case 'init': {
      const document = validateDocument(msg.document);
      if (!document.ok) return document;
      const facts = validateFacts(msg.facts);
      if (!facts.ok) return facts;
      if (!isRevision(msg.revision)) return fail('revision is not a whole number');
      const mode = validateMode(msg.mode);
      if (!mode.ok) return mode;
      const theme = validateTheme(msg.theme);
      if (!theme.ok) return theme;
      // The contract's init carries no images (they follow as `image` messages); accept one if sent.
      const images = validateImages(msg.images === undefined ? {} : msg.images);
      if (!images.ok) return images;
      return pass({
        type: 'init',
        document: document.value,
        facts: facts.value,
        revision: msg.revision,
        mode: mode.value,
        theme: theme.value,
        images: images.value,
      });
    }
    case 'apply': {
      const ops = validateOps(msg.ops);
      if (!ops.ok) return ops;
      if (!isRevision(msg.revision)) return fail('revision is not a whole number');
      return pass({ type: 'apply', ops: ops.value, revision: msg.revision });
    }
    case 'ack': {
      if (!isRevision(msg.local_seq)) return fail('local_seq is not a whole number');
      if (!isRevision(msg.revision)) return fail('revision is not a whole number');
      return pass({ type: 'ack', local_seq: msg.local_seq, revision: msg.revision });
    }
    case 'reject': {
      if (!isRevision(msg.local_seq)) return fail('local_seq is not a whole number');
      if (typeof msg.reason !== 'string') return fail('reason is not a string');
      const document = validateDocument(msg.document);
      if (!document.ok) return document;
      if (!isRevision(msg.revision)) return fail('revision is not a whole number');
      return pass({
        type: 'reject',
        local_seq: msg.local_seq,
        reason: msg.reason,
        document: document.value,
        revision: msg.revision,
      });
    }
    case 'facts': {
      const facts = validateFacts(msg.facts);
      if (!facts.ok) return facts;
      return pass({ type: 'facts', facts: facts.value });
    }
    case 'hint': {
      const out: InboundMessage = { type: 'hint' };
      if (msg.select !== undefined) {
        if (!isStringArray(msg.select, LIMITS.elements)) return fail('select is not a list of strings');
        out.select = msg.select;
      }
      if (msg.viewport !== undefined) {
        const vp = validateViewport(msg.viewport);
        if (!vp.ok) return vp;
        out.viewport = vp.value;
      }
      return pass(out);
    }
    case 'set_mode': {
      const mode = validateMode(msg.mode);
      if (!mode.ok) return mode;
      return pass({ type: 'set_mode', mode: mode.value });
    }
    case 'theme': {
      const theme = validateTheme(msg.theme);
      if (!theme.ok) return theme;
      return pass({ type: 'theme', theme: theme.value });
    }
    case 'image': {
      if (typeof msg.image_id !== 'string' || msg.image_id === '' || !isSafeKey(msg.image_id)) {
        return fail('image_id is not valid');
      }
      if (!isAllowedImageDataUrl(msg.data_url)) return fail('data_url is not an allowed image data URL');
      return pass({ type: 'image', image_id: msg.image_id, data_url: msg.data_url });
    }
    case 'export_request': {
      if (typeof msg.id !== 'string' || msg.id.length > 128) return fail('export id is not valid');
      return pass({ type: 'export_request', id: msg.id });
    }
    case 'ref_options': {
      if (typeof msg.id !== 'string' || msg.id === '' || msg.id.length > 128) return fail('request id is not valid');
      if (!Array.isArray(msg.options) || msg.options.length > REF_OPTIONS_MAX) return fail('options is not a short list');
      const options: RefOption[] = [];
      for (const raw of msg.options) {
        if (!isRecord(raw)) return fail('an option is not an object');
        const { kind, id, title } = raw;
        if (typeof kind !== 'string' || !(REF_OPTION_KINDS as readonly string[]).includes(kind)) {
          return fail('an option has an unknown kind');
        }
        if (typeof id !== 'string' || id === '' || id.length > 200) return fail('an option id is not valid');
        if (typeof title !== 'string' || [...title].length > LIMITS.label_chars) return fail('an option title is not valid');
        // Only the three fields are kept: nothing else an option carries is read.
        options.push({ kind, id, title });
      }
      return pass({ type: 'ref_options', id: msg.id, options });
    }
    case 'insets': {
      const sides = ['top', 'right', 'bottom', 'left'] as const;
      const out = { type: 'insets' as const, top: 0, right: 0, bottom: 0, left: 0 };
      for (const side of sides) {
        const value = msg[side];
        if (!isFiniteNumber(value) || value < 0 || value > 10000) return fail(`insets ${side} is not a size`);
        out[side] = value;
      }
      return pass(out);
    }
    case 'back':
      return pass({ type: 'back' });
    default:
      return fail('unknown type');
  }
}

/** What a live card may refer to (CONTRACT.md section 1). */
export const REF_OPTION_KINDS = ['thread', 'bead', 'session', 'artifact'] as const;
/** The most options one `ref_options` message may carry. */
export const REF_OPTIONS_MAX = 100;
