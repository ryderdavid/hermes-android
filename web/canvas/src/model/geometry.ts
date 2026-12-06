import { own } from './safe';
import type { CanvasDocument, CanvasElement, Fact, Facts } from './types';

export interface Box {
  x: number;
  y: number;
  w: number;
  h: number;
}

/** Keyed by a document's `kind`, which can be any string: a Map, never an object. */
export const DEFAULT_SIZE: ReadonlyMap<string, { w: number; h: number }> = new Map([
  ['node', { w: 160, h: 64 }],
  ['note', { w: 180, h: 120 }],
  ['image', { w: 240, h: 180 }],
  ['group', { w: 360, h: 260 }],
  ['card', { w: 260, h: 176 }],
]);
const FALLBACK_SIZE = { w: 160, h: 64 };

export function defaultSize(kind: string): { w: number; h: number } {
  return DEFAULT_SIZE.get(kind) ?? FALLBACK_SIZE;
}

function num(value: unknown, fallback: number): number {
  return typeof value === 'number' && Number.isFinite(value) ? value : fallback;
}

/** Where an element is drawn. Missing geometry falls back; nothing is written back. */
export function boxOf(el: CanvasElement): Box {
  const size = defaultSize(el.kind);
  return {
    x: num(el.x, 0),
    y: num(el.y, 0),
    w: Math.max(1, num(el.w, size.w)),
    h: Math.max(1, num(el.h, size.h)),
  };
}

export function positioned(doc: CanvasDocument): CanvasElement[] {
  return doc.elements.filter((el) => el.kind !== 'edge');
}

export function edgesOf(doc: CanvasDocument): CanvasElement[] {
  return doc.elements.filter((el) => el.kind === 'edge');
}

export function boundsOf(doc: CanvasDocument): Box | null {
  let minX = Infinity;
  let minY = Infinity;
  let maxX = -Infinity;
  let maxY = -Infinity;
  for (const el of positioned(doc)) {
    const b = boxOf(el);
    minX = Math.min(minX, b.x);
    minY = Math.min(minY, b.y);
    maxX = Math.max(maxX, b.x + b.w);
    maxY = Math.max(maxY, b.y + b.h);
  }
  if (!Number.isFinite(minX)) return null;
  return { x: minX, y: minY, w: maxX - minX, h: maxY - minY };
}

function overlaps(a: Box, b: Box, gap: number): boolean {
  return a.x < b.x + b.w + gap && b.x < a.x + a.w + gap && a.y < b.y + b.h + gap && b.y < a.y + a.h + gap;
}

/**
 * Where a new element of `size` goes: centred on `center` when nothing is
 * there, otherwise the nearest place around it that touches no existing
 * element. Groups do not block (a new element may be put inside one);
 * everything else that has a place does. Returns the top-left corner.
 */
export function freeSpot(
  doc: CanvasDocument,
  center: { x: number; y: number },
  size: { w: number; h: number },
  gap = 16,
): { x: number; y: number } {
  const taken = positioned(doc)
    .filter((el) => el.kind !== 'group')
    .map(boxOf);
  const base = { x: Math.round(center.x - size.w / 2), y: Math.round(center.y - size.h / 2) };
  const stepX = size.w + gap;
  const stepY = size.h + gap;
  for (let ring = 0; ring <= 12; ring += 1) {
    const cells: { dx: number; dy: number }[] = [];
    for (let dx = -ring; dx <= ring; dx += 1) {
      for (let dy = -ring; dy <= ring; dy += 1) {
        if (Math.max(Math.abs(dx), Math.abs(dy)) === ring) cells.push({ dx, dy });
      }
    }
    // Nearest first; below and to the right before above and to the left.
    cells.sort((a, b) => a.dx * a.dx + a.dy * a.dy - (b.dx * b.dx + b.dy * b.dy) || b.dy - a.dy || b.dx - a.dx);
    for (const cell of cells) {
      const spot = { x: base.x + cell.dx * stepX, y: base.y + cell.dy * stepY, w: size.w, h: size.h };
      if (!taken.some((box) => overlaps(spot, box, gap))) return { x: spot.x, y: spot.y };
    }
  }
  return base;
}

export function centerOf(b: Box): { x: number; y: number } {
  return { x: b.x + b.w / 2, y: b.y + b.h / 2 };
}

/** The point where the line from the centre of `b` towards `to` leaves `b`. */
export function borderPoint(b: Box, to: { x: number; y: number }): { x: number; y: number } {
  const c = centerOf(b);
  const dx = to.x - c.x;
  const dy = to.y - c.y;
  if (dx === 0 && dy === 0) return c;
  const sx = dx === 0 ? Infinity : b.w / 2 / Math.abs(dx);
  const sy = dy === 0 ? Infinity : b.h / 2 / Math.abs(dy);
  const s = Math.min(sx, sy);
  return { x: c.x + dx * s, y: c.y + dy * s };
}

/** What a live card shows. A card is stale when told so or when it has no facts. */
export interface CardView {
  title: string;
  status: string;
  detail: string;
  progress: number | null;
  readAt: string | null;
  stale: boolean;
  hasFacts: boolean;
}

const STATUSES = ['running', 'waiting', 'done', 'failed', 'open', 'closed', 'unknown'];

/**
 * A fact's text as plain text. The gateway copies a thread's goal or a
 * bead's description, which may be written with Markdown emphasis; a card
 * shows text only, so the markers are dropped and the words kept.
 */
export function plainText(text: string): string {
  return text
    .replace(/^\s{0,3}#{1,6}\s+/gm, '')
    .replace(/\*\*([^\n]+?)\*\*/g, '$1')
    .replace(/(?<!\w)__([^\n]+?)__(?!\w)/g, '$1')
    .replace(/`([^`\n]+)`/g, '$1')
    .replace(/(?<![\w*])\*(?!\s)([^*\n]+?)(?<!\s)\*(?![\w*])/g, '$1')
    .replace(/(?<!\w)_(?!\s)([^_\n]+?)(?<!\s)_(?!\w)/g, '$1')
    .replace(/\*\*/g, '');
}

export function cardView(el: CanvasElement, facts: Facts): CardView {
  const fact: Fact | undefined = own(facts, el.id);
  const label = typeof el.label === 'string' ? el.label : '';
  if (!fact) {
    return { title: label, status: 'unknown', detail: '', progress: null, readAt: null, stale: true, hasFacts: false };
  }
  const status = typeof fact.status === 'string' && STATUSES.includes(fact.status) ? fact.status : 'unknown';
  const progress =
    typeof fact.progress === 'number' && Number.isFinite(fact.progress)
      ? Math.min(1, Math.max(0, fact.progress))
      : null;
  return {
    title: typeof fact.title === 'string' && fact.title !== '' ? plainText(fact.title) : label,
    status,
    detail: typeof fact.detail === 'string' ? plainText(fact.detail) : '',
    progress,
    readAt: typeof fact.read_at === 'string' ? fact.read_at : null,
    stale: fact.stale === true,
    hasFacts: true,
  };
}

/** "09:14, 28 Nov" in UTC-independent local time; the raw text if it is not a date. */
export function formatReadAt(readAt: string | null): string {
  if (!readAt) return '';
  const date = new Date(readAt);
  if (Number.isNaN(date.getTime())) return readAt;
  const pad = (n: number) => String(n).padStart(2, '0');
  const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  return `${pad(date.getHours())}:${pad(date.getMinutes())}, ${date.getDate()} ${months[date.getMonth()]}`;
}

export function labelOf(el: CanvasElement): string {
  return typeof el.label === 'string' ? el.label : '';
}
