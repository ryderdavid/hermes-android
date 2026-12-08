// The Studio: one mock drawn in a closed shadow root with its pack, state,
// width class and theme (design MS1, MS4, MS5). Used by the live page and by
// the poster page, so a poster is exactly what the Studio draws.
import { applyRules, type Applied } from './rules';
import { buildTree, TreeRefused } from './tree';

export const PACKS: Record<string, string> = {
  'android-m3e': 'm3e.css',
  'ios-26': 'ios26.css',
  'macos-26': 'macos26.css',
  'web-saas': 'websaas.css',
};
export const STATES = ['populated', 'loading', 'empty', 'error'] as const;
export const WIDTH_CLASSES = ['compact', 'medium', 'expanded'] as const;
/** The width each class is drawn at, as the gateway's poster worker uses them. */
export const WIDTH_PX: Record<WidthClass, number> = { compact: 412, medium: 720, expanded: 1024 };
/** The height of an artboard frame at each width class: a device screen (design MS8b). */
export const FRAME_HEIGHT_PX: Record<WidthClass, number> = { compact: 892, medium: 1024, expanded: 768 };
export type MockState = (typeof STATES)[number];
export type WidthClass = (typeof WIDTH_CLASSES)[number];
export type Theme = 'light' | 'dark';

export type View = { pack: string; state: MockState; widthClass: WidthClass; theme: Theme };
export type Part = { mid: string; label: string };
export type Box = { x: number; y: number; w: number; h: number };

const MAX_LABEL = 200;

/** The visible label of a part: its text, else its accessible name, clipped to 200 characters. */
export function labelOf(element: Element): string {
  const text = (element.textContent ?? '').replace(/\s+/g, ' ').trim();
  const label =
    text ||
    element.getAttribute('aria-label') ||
    element.getAttribute('title') ||
    element.getAttribute('alt') ||
    '';
  return label.trim().slice(0, MAX_LABEL);
}

function ownText(element: Element): boolean {
  for (const child of Array.from(element.childNodes)) {
    if (child.nodeType === 3 && (child.textContent ?? '').trim()) return true;
  }
  return false;
}

export function isView(v: Partial<View>): v is View {
  return (
    typeof v.pack === 'string' && v.pack in PACKS &&
    STATES.includes(v.state as MockState) &&
    WIDTH_CLASSES.includes(v.widthClass as WidthClass) &&
    (v.theme === 'light' || v.theme === 'dark')
  );
}

export class Studio {
  readonly frame: HTMLElement;
  private readonly root: ShadowRoot;
  private readonly link: HTMLLinkElement;
  readonly screen: HTMLElement;
  private view: View = { pack: 'android-m3e', state: 'populated', widthClass: 'compact', theme: 'light' };
  private declaresLoading = false;
  private rules: unknown = [];
  applied: Applied | null = null;

  /**
   * [framed]: an artboard frame, drawn at its width class's device size and
   * clipped there, not fitted to the viewport (design MS8b).
   */
  constructor(
    private readonly doc: Document,
    container: HTMLElement,
    private readonly packBase = 'packs/',
    private readonly framed = false,
  ) {
    this.frame = doc.createElement('div');
    this.frame.className = 'mock-frame';
    container.appendChild(this.frame);
    this.root = this.frame.attachShadow({ mode: 'closed' });
    this.link = doc.createElement('link');
    this.link.setAttribute('rel', 'stylesheet');
    this.root.appendChild(this.link);
    // A tag no model selector names, so model element rules never reach it.
    this.screen = doc.createElement('mock-screen');
    this.screen.className = 'pk-root';
    this.root.appendChild(this.screen);
  }

  /** Resolves when the pack stylesheet has loaded (or failed). */
  packLoaded(): Promise<void> {
    if (this.link.sheet) return Promise.resolve();
    return new Promise((resolve) => {
      this.link.addEventListener('load', () => resolve(), { once: true });
      this.link.addEventListener('error', () => resolve(), { once: true });
      setTimeout(resolve, 3000);
    });
  }

  /** Draws [tree] and [rules] in place of what was drawn. Throws TreeRefused, leaving the old mock. */
  render(tree: unknown, rules: unknown): number {
    const scratch = this.doc.createElement('mock-screen');
    const count = buildTree(this.doc, scratch, tree);
    this.screen.replaceChildren(...Array.from(scratch.childNodes));
    this.rules = rules;
    this.applied = applyRules(this.root, this.screen, rules);
    this.declaresLoading = this.screen.querySelector('[data-state="loading"]') !== null;
    for (const element of Array.from(this.screen.querySelectorAll('[data-state="populated"], [data-state="populated"] *'))) {
      if (ownText(element)) element.setAttribute('data-pk-skeleton', '');
    }
    this.apply();
    return count;
  }

  setView(view: View): void {
    const reapply = view.state !== this.view.state && this.applied?.path === 'inline';
    this.view = view;
    this.apply();
    if (reapply) this.applied = applyRules(this.root, this.screen, this.rules, true);
  }

  getView(): View {
    return { ...this.view };
  }

  /** Loading is derived from the populated content when the mock declares none (MS5). */
  get derivedLoading(): boolean {
    return this.view.state === 'loading' && !this.declaresLoading;
  }

  private apply(): void {
    const file = PACKS[this.view.pack] ?? PACKS['android-m3e'];
    const href = `${this.packBase}${file}`;
    if (this.link.getAttribute('href') !== href) this.link.setAttribute('href', href);
    const derived = this.derivedLoading;
    this.screen.setAttribute('data-pack', this.view.pack);
    this.screen.setAttribute('data-state', derived ? 'populated' : this.view.state);
    this.screen.toggleAttribute('data-derived-loading', derived);
    this.screen.setAttribute('data-width-class', this.view.widthClass);
    this.screen.setAttribute('data-theme', this.view.theme);
    this.frame.setAttribute('data-width-class', this.view.widthClass);
    this.frame.setAttribute('data-theme', this.view.theme);
    this.fit();
  }

  /** Scales the frame down when the viewport is narrower than the width class. */
  fit(): void {
    if (this.framed) {
      const height = FRAME_HEIGHT_PX[this.view.widthClass];
      this.frame.style.setProperty('width', `${WIDTH_PX[this.view.widthClass]}px`);
      this.frame.style.setProperty('height', `${height}px`);
      this.frame.style.setProperty('overflow', 'hidden');
      this.screen.style.setProperty('min-height', `${height}px`);
      return;
    }
    const win = this.doc.defaultView;
    const available = win?.innerWidth || WIDTH_PX[this.view.widthClass];
    const width = WIDTH_PX[this.view.widthClass];
    const zoom = Math.min(1, available / width);
    this.frame.style.setProperty('width', `${width}px`);
    this.frame.style.setProperty('zoom', zoom < 1 ? zoom.toFixed(4) : '1');
    const height = (win?.innerHeight || 0) / zoom;
    this.screen.style.setProperty('min-height', height > 0 ? `${Math.round(height)}px` : '100vh');
  }

  /** Parts with a label, in document order, that are shown in the current state. */
  parts(): Part[] {
    const out: Part[] = [];
    for (const element of Array.from(this.screen.querySelectorAll('[data-mid]'))) {
      if (!this.visible(element)) continue;
      const label = labelOf(element);
      if (label) out.push({ mid: element.getAttribute('data-mid') ?? '', label });
      if (out.length >= 400) break;
    }
    return out;
  }

  private visible(element: Element): boolean {
    const state = this.screen.getAttribute('data-state');
    const owner = element.closest('[data-state]');
    return !owner || owner.getAttribute('data-state') === state;
  }

  /** The element with [mid], if drawn. */
  find(mid: string): Element | null {
    if (!/^[a-z][a-z0-9_-]{0,47}$/.test(mid)) return null;
    return this.screen.querySelector(`[data-mid="${mid}"]`);
  }

  /** The states in which the part [mid] is shown, or `null` when it is not in this mock (MS5). */
  statesOf(mid: string): MockState[] | null {
    const element = this.find(mid);
    if (!element) return null;
    const owner = element.closest('[data-state]');
    // The screen carries the state on show; it does not own its parts.
    if (!owner || owner === this.screen) return [...STATES];
    const state = owner.getAttribute('data-state');
    if (state === 'populated') return this.declaresLoading ? ['populated'] : ['populated', 'loading'];
    return STATES.filter((s) => s === state);
  }

  /** The nearest part at or above [target], if it is inside this mock. */
  partAt(target: EventTarget | null): Element | null {
    if (!target || !(target as Node).nodeType) return null;
    const node = target as Node;
    const element = node.nodeType === 1 ? (node as Element) : node.parentElement;
    const part = element?.closest('[data-mid]') ?? null;
    return part && this.screen.contains(part) ? part : null;
  }

  /** Listens for clicks inside the mock (closed root: only this object can). */
  onClick(handler: (event: MouseEvent) => void): void {
    this.root.addEventListener('click', handler as EventListener, true);
  }

  boxOf(element: Element): Box {
    const r = element.getBoundingClientRect();
    return { x: r.left, y: r.top, w: r.width, h: r.height };
  }
}

export { TreeRefused };
