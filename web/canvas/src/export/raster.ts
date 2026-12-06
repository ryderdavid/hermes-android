/**
 * Draws a contract document onto a 2D canvas and returns a PNG data URL.
 * It works from the document alone, so every engine exports the same
 * picture, and it needs no network: images are the data URLs the app sent.
 */
import {
  type Box,
  borderPoint,
  boundsOf,
  boxOf,
  cardView,
  centerOf,
  edgesOf,
  formatReadAt,
  labelOf,
  positioned,
} from '../model/geometry';
import { own } from '../model/safe';
import type { CanvasDocument, CanvasElement, Facts, Theme } from '../model/types';
import { type ResolvedColors, resolveColors } from '../ui/theme';

export interface ExportLayout {
  width: number;
  height: number;
  scale: number;
  originX: number;
  originY: number;
}

const PADDING = 32;
const EMPTY_SIDE = 256;

/** The pixel size of the export: whole document, long side at most `maxSide`. */
export function exportLayout(doc: CanvasDocument, maxSide: number): ExportLayout {
  const bounds = boundsOf(doc);
  if (!bounds) {
    const side = Math.min(EMPTY_SIDE, maxSide);
    return { width: side, height: side, scale: 1, originX: 0, originY: 0 };
  }
  const w = bounds.w + PADDING * 2;
  const h = bounds.h + PADDING * 2;
  const scale = Math.min(2, maxSide / Math.max(w, h));
  return {
    width: Math.max(1, Math.min(maxSide, Math.round(w * scale))),
    height: Math.max(1, Math.min(maxSide, Math.round(h * scale))),
    scale,
    originX: bounds.x - PADDING,
    originY: bounds.y - PADDING,
  };
}

function loadImage(url: string): Promise<HTMLImageElement | null> {
  return new Promise((resolve) => {
    const img = new Image();
    img.onload = () => resolve(img);
    img.onerror = () => resolve(null);
    img.src = url;
  });
}

function wrap(ctx: CanvasRenderingContext2D, text: string, maxWidth: number, maxLines: number): string[] {
  const lines: string[] = [];
  for (const paragraph of text.split('\n')) {
    let line = '';
    for (const word of paragraph.split(/\s+/)) {
      const next = line ? `${line} ${word}` : word;
      if (line && ctx.measureText(next).width > maxWidth) {
        lines.push(line);
        line = word;
      } else {
        line = next;
      }
    }
    lines.push(line);
  }
  if (lines.length > maxLines) {
    const kept = lines.slice(0, maxLines);
    kept[maxLines - 1] = `${kept[maxLines - 1] ?? ''}…`;
    return kept;
  }
  return lines;
}

function toneColor(tone: unknown, colors: ResolvedColors): string {
  switch (tone) {
    case 'ok':
      return colors.ok;
    case 'warn':
      return colors.warn;
    case 'bad':
      return colors.bad;
    case 'info':
      return colors.info;
    default:
      return colors.outline;
  }
}

function roundRect(ctx: CanvasRenderingContext2D, b: Box, r: number): void {
  const radius = Math.min(r, b.w / 2, b.h / 2);
  ctx.beginPath();
  ctx.moveTo(b.x + radius, b.y);
  ctx.arcTo(b.x + b.w, b.y, b.x + b.w, b.y + b.h, radius);
  ctx.arcTo(b.x + b.w, b.y + b.h, b.x, b.y + b.h, radius);
  ctx.arcTo(b.x, b.y + b.h, b.x, b.y, radius);
  ctx.arcTo(b.x, b.y, b.x + b.w, b.y, radius);
  ctx.closePath();
}

function drawText(
  ctx: CanvasRenderingContext2D,
  text: string,
  b: Box,
  color: string,
  options: { size?: number; bold?: boolean; align?: 'center' | 'left'; top?: boolean } = {},
): void {
  if (!text) return;
  const size = options.size ?? 14;
  ctx.font = `${options.bold ? '600 ' : ''}${size}px sans-serif`;
  ctx.fillStyle = color;
  ctx.textBaseline = 'middle';
  const lineHeight = size * 1.3;
  const pad = 8;
  const maxLines = Math.max(1, Math.floor((b.h - pad) / lineHeight));
  const lines = wrap(ctx, text, Math.max(10, b.w - pad * 2), maxLines);
  const block = lines.length * lineHeight;
  let y = options.top ? b.y + pad + lineHeight / 2 : b.y + b.h / 2 - block / 2 + lineHeight / 2;
  for (const line of lines) {
    if (options.align === 'left') {
      ctx.textAlign = 'left';
      ctx.fillText(line, b.x + pad, y);
    } else {
      ctx.textAlign = 'center';
      ctx.fillText(line, b.x + b.w / 2, y);
    }
    y += lineHeight;
  }
}

function drawElement(
  ctx: CanvasRenderingContext2D,
  el: CanvasElement,
  facts: Facts,
  images: Map<string, HTMLImageElement>,
  colors: ResolvedColors,
): void {
  const b = boxOf(el);
  const label = labelOf(el);
  ctx.lineWidth = 1.5;
  ctx.setLineDash([]);
  switch (el.kind) {
    case 'group': {
      roundRect(ctx, b, 12);
      ctx.setLineDash([6, 4]);
      ctx.strokeStyle = colors.outline;
      ctx.stroke();
      ctx.setLineDash([]);
      drawText(ctx, label, { ...b, h: 32 }, colors.on_surface_variant, { align: 'left', size: 13, bold: true });
      return;
    }
    case 'node': {
      ctx.fillStyle = colors.surface_container;
      ctx.strokeStyle = toneColor(el.tone, colors);
      if (el.shape === 'diamond') {
        const c = centerOf(b);
        ctx.beginPath();
        ctx.moveTo(c.x, b.y);
        ctx.lineTo(b.x + b.w, c.y);
        ctx.lineTo(c.x, b.y + b.h);
        ctx.lineTo(b.x, c.y);
        ctx.closePath();
      } else {
        roundRect(ctx, b, el.shape === 'pill' ? b.h / 2 : 8);
      }
      ctx.fill();
      ctx.stroke();
      drawText(ctx, label, b, colors.on_surface);
      return;
    }
    case 'note': {
      roundRect(ctx, b, 4);
      ctx.fillStyle = colors.surface_container;
      ctx.fill();
      ctx.strokeStyle = toneColor(el.tone, colors);
      ctx.stroke();
      drawText(ctx, label, b, colors.on_surface, { align: 'left', top: true, size: 13 });
      return;
    }
    case 'image': {
      const img = typeof el.image_id === 'string' ? images.get(el.image_id) : undefined;
      roundRect(ctx, b, 4);
      ctx.fillStyle = colors.surface_container;
      ctx.fill();
      if (img && img.width > 0 && img.height > 0) {
        const s = Math.min(b.w / img.width, b.h / img.height);
        const w = img.width * s;
        const h = img.height * s;
        ctx.drawImage(img, b.x + (b.w - w) / 2, b.y + (b.h - h) / 2, w, h);
      } else {
        drawText(ctx, typeof el.alt === 'string' && el.alt ? el.alt : label || 'Image', b, colors.on_surface_variant);
      }
      ctx.strokeStyle = colors.outline;
      roundRect(ctx, b, 4);
      ctx.stroke();
      return;
    }
    case 'card': {
      const view = cardView(el, facts);
      roundRect(ctx, b, 12);
      ctx.fillStyle = colors.surface_container;
      ctx.fill();
      if (view.stale) ctx.setLineDash([5, 4]);
      ctx.strokeStyle = view.stale ? colors.outline : colors.primary;
      ctx.stroke();
      ctx.setLineDash([]);
      drawText(ctx, view.title, { ...b, h: Math.min(b.h, 44) }, colors.on_surface, { align: 'left', bold: true });
      const statusText = view.stale ? `STALE${view.hasFacts ? ` · last ${view.status}` : ''}` : view.status;
      drawText(ctx, statusText, { ...b, y: b.y + 36, h: 28 }, colors.on_surface_variant, { align: 'left', size: 12 });
      drawText(ctx, view.detail, { ...b, y: b.y + 60, h: Math.max(20, b.h - 96) }, colors.on_surface_variant, {
        align: 'left',
        size: 12,
        top: true,
      });
      const asOf = view.readAt ? `as of ${formatReadAt(view.readAt)}` : 'no reading yet';
      drawText(ctx, asOf, { ...b, y: b.y + b.h - 28, h: 24 }, colors.on_surface_variant, { align: 'left', size: 11 });
      return;
    }
    default: {
      roundRect(ctx, b, 6);
      ctx.setLineDash([3, 3]);
      ctx.strokeStyle = colors.outline;
      ctx.stroke();
      ctx.setLineDash([]);
      drawText(ctx, `[${el.kind}] ${label}`, b, colors.on_surface_variant, { size: 12 });
    }
  }
}

function drawEdge(
  ctx: CanvasRenderingContext2D,
  edge: CanvasElement,
  boxes: Map<string, Box>,
  colors: ResolvedColors,
): void {
  const from = typeof edge.source === 'string' ? boxes.get(edge.source) : undefined;
  const to = typeof edge.target === 'string' ? boxes.get(edge.target) : undefined;
  if (!from || !to) return;
  const a = borderPoint(from, centerOf(to));
  const z = borderPoint(to, centerOf(from));
  ctx.strokeStyle = colors.on_surface_variant;
  ctx.fillStyle = colors.on_surface_variant;
  ctx.lineWidth = 1.5;
  ctx.setLineDash([]);
  ctx.beginPath();
  ctx.moveTo(a.x, a.y);
  ctx.lineTo(z.x, z.y);
  ctx.stroke();
  if (edge.directed !== false) {
    const angle = Math.atan2(z.y - a.y, z.x - a.x);
    const size = 9;
    ctx.beginPath();
    ctx.moveTo(z.x, z.y);
    ctx.lineTo(z.x - size * Math.cos(angle - 0.4), z.y - size * Math.sin(angle - 0.4));
    ctx.lineTo(z.x - size * Math.cos(angle + 0.4), z.y - size * Math.sin(angle + 0.4));
    ctx.closePath();
    ctx.fill();
  }
  const label = labelOf(edge);
  if (label) {
    ctx.font = '12px sans-serif';
    const mx = (a.x + z.x) / 2;
    const my = (a.y + z.y) / 2;
    const text = label.length > 60 ? `${label.slice(0, 59)}…` : label;
    const w = ctx.measureText(text).width + 8;
    ctx.fillStyle = colors.surface;
    ctx.fillRect(mx - w / 2, my - 9, w, 18);
    ctx.fillStyle = colors.on_surface;
    ctx.textAlign = 'center';
    ctx.textBaseline = 'middle';
    ctx.fillText(text, mx, my);
  }
}

const KIND_ORDER: ReadonlyMap<string, number> = new Map([
  ['group', 0],
  ['image', 1],
]);
const orderOf = (kind: string): number => KIND_ORDER.get(kind) ?? 2;

export async function rasterizeDocument(
  doc: CanvasDocument,
  facts: Facts,
  imageUrls: Record<string, string>,
  theme: Theme,
  maxSide: number,
): Promise<string> {
  const layout = exportLayout(doc, maxSide);
  const canvas = document.createElement('canvas');
  canvas.width = layout.width;
  canvas.height = layout.height;
  const ctx = canvas.getContext('2d');
  if (!ctx) throw new Error('This view cannot draw an image');
  const colors = resolveColors(theme);

  const images = new Map<string, HTMLImageElement>();
  for (const el of doc.elements) {
    if (el.kind !== 'image' || typeof el.image_id !== 'string' || images.has(el.image_id)) continue;
    const url = own(imageUrls, el.image_id);
    if (!url) continue;
    const img = await loadImage(url);
    if (img) images.set(el.image_id, img);
  }

  ctx.fillStyle = colors.surface;
  ctx.fillRect(0, 0, layout.width, layout.height);
  ctx.scale(layout.scale, layout.scale);
  ctx.translate(-layout.originX, -layout.originY);

  const boxes = new Map<string, Box>();
  const drawn = positioned(doc);
  for (const el of drawn) boxes.set(el.id, boxOf(el));
  const ordered = drawn
    .map((el, i) => ({ el, i }))
    .sort((a, b) => orderOf(a.el.kind) - orderOf(b.el.kind) || a.i - b.i);
  for (const { el } of ordered) {
    if (el.kind === 'group') drawElement(ctx, el, facts, images, colors);
  }
  for (const edge of edgesOf(doc)) drawEdge(ctx, edge, boxes, colors);
  for (const { el } of ordered) {
    if (el.kind !== 'group') drawElement(ctx, el, facts, images, colors);
  }
  return canvas.toDataURL('image/png');
}
