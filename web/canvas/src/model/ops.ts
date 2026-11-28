/**
 * Applies contract operations to a document. Pure: the input document is
 * never mutated, and elements an operation does not touch are kept as the
 * very same objects, so unknown kinds and unknown fields survive untouched.
 *
 * The rules mirror the gateway's (CONTRACT.md sections 1 to 3) so that the
 * page refuses locally what the gateway would refuse.
 */
import { ID_PATTERN, LIMITS, byteLength, jsonBytes } from './limits';
import { isSafeKey, jsonProblem } from './safe';
import {
  type AnyOp,
  type CanvasDocument,
  type CanvasElement,
  type DocOp,
  isHintOp,
} from './types';

export type OpErrorReason =
  | 'unknown_element'
  | 'duplicate_element'
  | 'invalid_op'
  | 'limit_exceeded';

export interface OpError {
  reason: OpErrorReason;
  message: string;
  index?: number;
  id?: string;
  limit?: keyof typeof LIMITS;
}

export type ApplyResult =
  | { ok: true; document: CanvasDocument; changed: string[] }
  | { ok: false; error: OpError };

export interface ApplyOptions {
  /**
   * Strict (default) refuses the whole batch on the first invalid
   * operation, as the gateway does. Lenient skips invalid operations and
   * reports them: used for operations the gateway has already accepted.
   */
  lenient?: boolean;
  /** Check the count and size limits (default true). */
  enforceLimits?: boolean;
}

export interface LenientResult {
  document: CanvasDocument;
  changed: string[];
  skipped: OpError[];
}

class Refusal extends Error {
  constructor(readonly detail: OpError) {
    super(detail.message);
  }
}

function refuse(detail: OpError): never {
  throw new Refusal(detail);
}

function checkElementFields(el: Record<string, unknown>, index: number): void {
  const problem = jsonProblem(el);
  if (problem) refuse({ reason: 'invalid_op', index, message: `the element ${problem}` });
  if (el.label !== undefined) {
    if (typeof el.label !== 'string') {
      refuse({ reason: 'invalid_op', index, message: 'label must be a string' });
    }
    if ([...el.label].length > LIMITS.label_chars) {
      refuse({
        reason: 'limit_exceeded',
        index,
        limit: 'label_chars',
        message: `A label can have at most ${LIMITS.label_chars} characters`,
      });
    }
  }
  if (el.data !== undefined) {
    if (typeof el.data !== 'object' || el.data === null || Array.isArray(el.data)) {
      refuse({ reason: 'invalid_op', index, message: 'data must be an object' });
    }
    if (jsonBytes(el.data) > LIMITS.data_bytes) {
      refuse({
        reason: 'limit_exceeded',
        index,
        limit: 'data_bytes',
        message: `data can be at most ${LIMITS.data_bytes} bytes`,
      });
    }
  }
  for (const key of ['x', 'y', 'w', 'h'] as const) {
    const value = el[key];
    if (value !== undefined && (typeof value !== 'number' || !Number.isFinite(value))) {
      refuse({ reason: 'invalid_op', index, message: `${key} must be a finite number` });
    }
  }
  for (const key of ['parent', 'source', 'target'] as const) {
    const value = el[key];
    if (value !== undefined && typeof value !== 'string') {
      refuse({ reason: 'invalid_op', index, message: `${key} must be an element id` });
    }
  }
}

/** A working copy that keeps order and gives lookups by id. */
class Draft {
  elements: CanvasElement[];
  /** Set by `set_engine_data`: the block to store, or null to remove it. */
  engineData: { value: Record<string, unknown> | null } | null = null;
  private index = new Map<string, number>();

  constructor(doc: CanvasDocument) {
    this.elements = doc.elements.slice();
    this.reindex();
  }

  private reindex(): void {
    this.index.clear();
    this.elements.forEach((el, i) => this.index.set(el.id, i));
  }

  has(id: string): boolean {
    return this.index.has(id);
  }

  get(id: string): CanvasElement | undefined {
    const i = this.index.get(id);
    return i === undefined ? undefined : this.elements[i];
  }

  add(el: CanvasElement): void {
    this.index.set(el.id, this.elements.length);
    this.elements.push(el);
  }

  replace(el: CanvasElement): void {
    const i = this.index.get(el.id);
    if (i !== undefined) this.elements[i] = el;
  }

  /** Removes `id`, every edge touching it, and clears `parent` on children. */
  remove(id: string): string[] {
    const touched: string[] = [];
    const next: CanvasElement[] = [];
    for (const el of this.elements) {
      if (el.id === id) {
        touched.push(el.id);
        continue;
      }
      if (el.kind === 'edge' && (el.source === id || el.target === id)) {
        touched.push(el.id);
        continue;
      }
      if (el.parent === id) {
        const { parent: _parent, ...rest } = el;
        next.push(rest as CanvasElement);
        touched.push(el.id);
        continue;
      }
      next.push(el);
    }
    this.elements = next;
    this.reindex();
    return touched;
  }
}

function applyOne(draft: Draft, op: DocOp, index: number, changed: Set<string>): void {
  switch (op.op) {
    case 'create': {
      const el = op.element;
      if (typeof el !== 'object' || el === null) {
        refuse({ reason: 'invalid_op', index, message: 'create needs an element' });
      }
      if (typeof el.id !== 'string' || !ID_PATTERN.test(el.id)) {
        refuse({ reason: 'invalid_op', index, message: 'element id is not valid' });
      }
      if (typeof el.kind !== 'string' || el.kind === '') {
        refuse({ reason: 'invalid_op', index, message: 'element kind is missing' });
      }
      if (draft.has(el.id)) {
        refuse({ reason: 'duplicate_element', index, id: el.id, message: `"${el.id}" already exists` });
      }
      checkElementFields(el, index);
      if (el.kind === 'edge') {
        for (const end of [el.source, el.target]) {
          if (typeof end !== 'string') {
            refuse({ reason: 'invalid_op', index, message: 'an edge needs source and target' });
          }
          if (!draft.has(end)) {
            refuse({ reason: 'unknown_element', index, id: end, message: `"${end}" does not exist` });
          }
        }
      }
      draft.add(el);
      changed.add(el.id);
      return;
    }
    case 'connect': {
      if (typeof op.id !== 'string' || !ID_PATTERN.test(op.id)) {
        refuse({ reason: 'invalid_op', index, message: 'edge id is not valid' });
      }
      if (draft.has(op.id)) {
        refuse({ reason: 'duplicate_element', index, id: op.id, message: `"${op.id}" already exists` });
      }
      for (const end of [op.source, op.target]) {
        if (typeof end !== 'string') {
          refuse({ reason: 'invalid_op', index, message: 'connect needs source and target' });
        }
        if (!draft.has(end)) {
          refuse({ reason: 'unknown_element', index, id: end, message: `"${end}" does not exist` });
        }
      }
      const edge: CanvasElement = {
        id: op.id,
        kind: 'edge',
        label: typeof op.label === 'string' ? op.label : '',
        source: op.source,
        target: op.target,
      };
      if (typeof op.directed === 'boolean') edge.directed = op.directed;
      checkElementFields(edge, index);
      draft.add(edge);
      changed.add(edge.id);
      return;
    }
    case 'update': {
      const current = draft.get(op.id);
      if (!current) {
        refuse({ reason: 'unknown_element', index, id: op.id, message: `"${op.id}" does not exist` });
      }
      const patch = op.patch;
      if (typeof patch !== 'object' || patch === null || Array.isArray(patch)) {
        refuse({ reason: 'invalid_op', index, message: 'update needs a patch object' });
      }
      if (Object.hasOwn(patch, 'id') || Object.hasOwn(patch, 'kind')) {
        refuse({ reason: 'invalid_op', index, message: 'a patch cannot change id or kind' });
      }
      const next: Record<string, unknown> = { ...current };
      for (const [key, value] of Object.entries(patch)) {
        // Assigning to `__proto__` would replace the element's prototype.
        if (!isSafeKey(key)) {
          refuse({ reason: 'invalid_op', index, message: `a patch cannot set "${key}"` });
        }
        if (value === null) delete next[key];
        else next[key] = value;
      }
      checkElementFields(next, index);
      if (current.kind === 'edge') {
        for (const end of [next.source, next.target]) {
          if (typeof end !== 'string') {
            refuse({ reason: 'invalid_op', index, message: 'an edge needs source and target' });
          }
          if (!draft.has(end)) {
            refuse({ reason: 'unknown_element', index, id: end, message: `"${end}" does not exist` });
          }
        }
      }
      draft.replace(next as CanvasElement);
      changed.add(op.id);
      return;
    }
    case 'delete': {
      if (!draft.has(op.id)) {
        refuse({ reason: 'unknown_element', index, id: op.id, message: `"${op.id}" does not exist` });
      }
      for (const id of draft.remove(op.id)) changed.add(id);
      return;
    }
    case 'set_engine_data': {
      const value = op.engine_data;
      if (value === null) {
        draft.engineData = { value: null };
        return;
      }
      if (typeof value !== 'object' || Array.isArray(value)) {
        refuse({ reason: 'invalid_op', index, message: 'engine_data must be an object or null' });
      }
      const problem = jsonProblem(value);
      if (problem) refuse({ reason: 'invalid_op', index, message: `engine_data ${problem}` });
      draft.engineData = { value };
      return;
    }
    default:
      refuse({ reason: 'invalid_op', index, message: 'unknown operation' });
  }
}

/** The document after a batch: the draft's elements, and `engine_data` if the batch wrote it. */
function finish(doc: CanvasDocument, draft: Draft): CanvasDocument {
  const next: CanvasDocument = { ...doc, elements: draft.elements };
  if (draft.engineData) {
    if (draft.engineData.value === null) delete next.engine_data;
    else next.engine_data = draft.engineData.value;
  }
  return next;
}

function checkDocumentLimits(doc: CanvasDocument): void {
  if (doc.elements.length > LIMITS.elements) {
    refuse({
      reason: 'limit_exceeded',
      limit: 'elements',
      message: `A canvas can hold at most ${LIMITS.elements} elements`,
    });
  }
  const imageIds = new Set<string>();
  for (const el of doc.elements) {
    if (el.kind === 'image' && typeof el.image_id === 'string') imageIds.add(el.image_id);
  }
  if (imageIds.size > LIMITS.images) {
    refuse({
      reason: 'limit_exceeded',
      limit: 'images',
      message: `A canvas can hold at most ${LIMITS.images} images`,
    });
  }
  if (byteLength(JSON.stringify(doc)) > LIMITS.document_bytes) {
    refuse({
      reason: 'limit_exceeded',
      limit: 'document_bytes',
      message: 'The canvas is too large to save',
    });
  }
}

/**
 * Strict, atomic application: either every operation applies or the
 * document comes back unchanged with the reason. Hints are ignored here.
 */
export function applyOps(
  doc: CanvasDocument,
  ops: readonly AnyOp[],
  options: ApplyOptions = {},
): ApplyResult {
  const enforce = options.enforceLimits !== false;
  try {
    if (enforce && ops.length > LIMITS.ops_per_batch) {
      refuse({
        reason: 'limit_exceeded',
        limit: 'ops_per_batch',
        message: `A batch can hold at most ${LIMITS.ops_per_batch} operations`,
      });
    }
    const draft = new Draft(doc);
    const changed = new Set<string>();
    ops.forEach((op, index) => {
      if (isHintOp(op)) return;
      applyOne(draft, op, index, changed);
    });
    const next = finish(doc, draft);
    if (enforce) checkDocumentLimits(next);
    return { ok: true, document: next, changed: [...changed] };
  } catch (err) {
    if (err instanceof Refusal) return { ok: false, error: err.detail };
    throw err;
  }
}

/**
 * Applies operations the gateway has already accepted. An operation that
 * cannot be applied here is skipped and reported; the rest still apply.
 */
export function applyOpsLenient(doc: CanvasDocument, ops: readonly AnyOp[]): LenientResult {
  const draft = new Draft(doc);
  const changed = new Set<string>();
  const skipped: OpError[] = [];
  ops.forEach((op, index) => {
    if (isHintOp(op)) return;
    try {
      applyOne(draft, op, index, changed);
    } catch (err) {
      if (err instanceof Refusal) skipped.push(err.detail);
      else throw err;
    }
  });
  return { document: finish(doc, draft), changed: [...changed], skipped };
}
