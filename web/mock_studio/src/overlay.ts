// The Target overlay: the selection outline and the comment pins (design MS7).
// Drawn in the page's own document, outside the mock's shadow root, so no
// model selector can reach or restyle it. Positions follow the mock's layout.
import type { Studio } from './studio';

export type PinStatus = 'unsent' | 'open' | 'done';
export type Pin = { n: number; mid: string; status: PinStatus };

const HEX = /^#[0-9a-fA-F]{6}$/;

export class Overlay {
  private readonly layer: HTMLElement;
  private readonly outline: HTMLElement;
  private selected: string | null = null;
  private pins: Pin[] = [];

  constructor(private readonly doc: Document, private readonly studio: Studio) {
    this.layer = doc.createElement('div');
    this.layer.className = 'mock-overlay';
    this.layer.setAttribute('aria-hidden', 'true');
    this.outline = doc.createElement('div');
    this.outline.className = 'mock-outline';
    this.layer.appendChild(this.outline);
    doc.body.appendChild(this.layer);
  }

  /** The app's primary and on-primary colours, and any [more] page colours by variable, as `#rrggbb`. */
  setAccent(primary: unknown, onPrimary: unknown, more: Record<string, unknown> = {}): void {
    const style = this.doc.documentElement.style;
    for (const [name, value] of Object.entries({ '--hermes-primary': primary, '--hermes-on-primary': onPrimary, ...more })) {
      if (typeof value === 'string' && HEX.test(value)) style.setProperty(name, value);
    }
  }

  setReducedMotion(on: boolean): void {
    this.doc.documentElement.toggleAttribute('data-reduced-motion', on);
  }

  select(mid: string | null): void {
    this.selected = mid;
    this.layout();
  }

  setPins(pins: Pin[]): void {
    this.pins = pins;
    this.layout();
  }

  /** Places the outline and the pins on their parts now. */
  layout(): void {
    const win = this.doc.defaultView;
    const sx = win?.scrollX ?? 0;
    const sy = win?.scrollY ?? 0;
    const target = this.selected ? this.studio.find(this.selected) : null;
    if (target && this.shown(target)) {
      const box = this.studio.boxOf(target);
      this.place(this.outline, box.x + sx - 2, box.y + sy - 2, box.w + 4, box.h + 4);
      this.outline.toggleAttribute('hidden', false);
    } else {
      this.outline.toggleAttribute('hidden', true);
    }
    for (const old of Array.from(this.layer.querySelectorAll('.mock-pin'))) old.remove();
    for (const pin of this.pins) {
      const part = this.studio.find(pin.mid);
      if (!part || !this.shown(part)) continue;
      const box = this.studio.boxOf(part);
      const disc = this.doc.createElement('div');
      disc.className = 'mock-pin';
      disc.setAttribute('data-status', pin.status);
      disc.textContent = String(pin.n);
      this.place(disc, box.x + sx + box.w - 12, box.y + sy - 12, 24, 24);
      this.layer.appendChild(disc);
    }
  }

  private shown(element: Element): boolean {
    const box = this.studio.boxOf(element);
    return box.w > 0 || box.h > 0;
  }

  private place(element: HTMLElement, x: number, y: number, w: number, h: number): void {
    element.style.setProperty('left', `${Math.round(x)}px`);
    element.style.setProperty('top', `${Math.round(y)}px`);
    element.style.setProperty('width', `${Math.round(w)}px`);
    element.style.setProperty('height', `${Math.round(h)}px`);
  }
}
