import type { CanvasDocument } from './types';

const ALPHABET = 'abcdefghijklmnopqrstuvwxyz0123456789';

function randomSuffix(length: number): string {
  const bytes = new Uint8Array(length);
  crypto.getRandomValues(bytes);
  let out = '';
  for (const b of bytes) out += ALPHABET[b % ALPHABET.length];
  return out;
}

const PREFIX: ReadonlyMap<string, string> = new Map([
  ['node', 'n'],
  ['note', 't'],
  ['image', 'i'],
  ['group', 'g'],
  ['card', 'c'],
  ['edge', 'e'],
]);

/** A fresh id matching the contract's pattern that is not in the document. */
export function newElementId(doc: CanvasDocument, kind: string, taken?: Set<string>): string {
  const used = new Set(doc.elements.map((el) => el.id));
  const prefix = PREFIX.get(kind) ?? 'x';
  for (;;) {
    const id = `${prefix}_${randomSuffix(10)}`;
    if (!used.has(id) && !taken?.has(id)) {
      taken?.add(id);
      return id;
    }
  }
}
