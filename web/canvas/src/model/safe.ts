/**
 * Guards for objects whose keys come from a document or a message.
 *
 * Three key names are never accepted from outside: an assignment to
 * `__proto__` changes an object's prototype, and `constructor` and
 * `prototype` name things every object or function already has. Lookups
 * keyed by outside data go through `own`, or through a `Map`.
 */
import { LIMITS } from './limits';

export const UNSAFE_KEYS: readonly string[] = ['__proto__', 'constructor', 'prototype'];

/** The deepest nesting accepted in an element, a patch, a fact or `engine_data`. */
export const MAX_NESTING_DEPTH = LIMITS.nesting_depth;

export function isSafeKey(key: string): boolean {
  return key !== '__proto__' && key !== 'constructor' && key !== 'prototype';
}

/** The value `map` itself holds for `key`: nothing inherited is ever returned. */
export function own<T>(map: Readonly<Record<string, T>>, key: string): T | undefined {
  return Object.hasOwn(map, key) ? map[key] : undefined;
}

/**
 * Why a JSON value is not accepted, or null. It is refused when an object
 * inside it, at any depth, has one of the unsafe keys, or when it nests
 * deeper than `maxDepth` (the value itself is level 1).
 */
export function jsonProblem(value: unknown, maxDepth: number = MAX_NESTING_DEPTH): string | null {
  return walk(value, 1, maxDepth);
}

function walk(value: unknown, depth: number, maxDepth: number): string | null {
  if (typeof value !== 'object' || value === null) return null;
  if (depth > maxDepth) return `is nested deeper than ${maxDepth} levels`;
  if (Array.isArray(value)) {
    for (const item of value) {
      const problem = walk(item, depth + 1, maxDepth);
      if (problem) return problem;
    }
    return null;
  }
  for (const key of Object.keys(value)) {
    if (!isSafeKey(key)) return `has the key "${key}", which is not accepted`;
    const problem = walk((value as Record<string, unknown>)[key], depth + 1, maxDepth);
    if (problem) return problem;
  }
  return null;
}
