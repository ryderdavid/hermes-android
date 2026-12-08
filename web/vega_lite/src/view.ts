// Draws one Vega-Lite view with the bundled vega, vega-lite and
// vega-interpreter. Expressions run in the interpreter, never through eval
// or Function (the page's CSP has no 'unsafe-eval' and Trusted Types refuse
// every string sink), and the loader refuses every load: data is inline.
import { parse, View } from 'vega';
import { expressionInterpreter } from 'vega-interpreter';
import { compile } from 'vega-lite';
import { isSingleView, Refused, type Theme, type Wrapper } from './wrapper';

/** `live` in the workspace (brushing, cross-filter); `poster` for the inline still. */
export type Mode = 'live' | 'poster';

const refuse = (): Promise<never> => Promise.reject(new Error('no loads in a Hermes Vega-Lite view'));

/** A loader that loads nothing: no data URL, no image, no file. */
const NO_LOADS = { options: {}, sanitize: refuse, load: refuse, http: refuse, file: refuse };

/**
 * Vega's canvas handler finds the item under a pointer on pointermove and
 * gives pointerdown that item; a mouse hovers first, a finger does not, so
 * a brush that must start inside the view would never start. A finger's
 * pointerdown is preceded by a pointermove at the same point.
 */
function hoverFirst(event: PointerEvent): void {
  if (event.pointerType === 'mouse' || !event.isTrusted) return;
  const { clientX, clientY, screenX, screenY, pointerId, pointerType, isPrimary } = event;
  event.target?.dispatchEvent(
    new PointerEvent('pointermove', { clientX, clientY, screenX, screenY, pointerId, pointerType, isPrimary, bubbles: true }),
  );
}

export type Drawn = { width: number; height: number };

export class Chart {
  private view: View | null = null;
  private readonly box: HTMLElement;

  constructor(private readonly doc: Document, container: HTMLElement) {
    this.box = doc.createElement('div');
    this.box.className = 'chart';
    container.appendChild(this.box);
  }

  /** Replaces the current view with [wrapper]'s spec. Throws [Refused]. */
  async render(wrapper: Wrapper, theme: Theme, mode: Mode): Promise<Drawn> {
    this.clear();
    this.doc.documentElement.setAttribute('data-mode', mode);
    this.doc.documentElement.setAttribute('data-theme', theme.dark ? 'dark' : 'light');
    const spec: Record<string, unknown> = { ...wrapper.spec };
    const single = isSingleView(spec);
    if (single) {
      // A single view takes the page's width; the poster's height too, so
      // the still fills the card's frame.
      spec.width = 'container';
      if (mode === 'poster') spec.height = 'container';
      spec.autosize = { type: 'fit', contains: 'padding' };
    }
    this.box.classList.toggle('fill', single);
    let runtime;
    try {
      const vega = compile(spec as never, { config: theme.config as never }).spec;
      runtime = parse(vega, undefined, { ast: true });
    } catch {
      throw new Refused('invalid_spec');
    }
    const view = new View(runtime, {
      expr: expressionInterpreter,
      loader: NO_LOADS as never,
      renderer: 'canvas',
      container: this.box,
      hover: mode === 'live',
      logLevel: 0,
    });
    this.view = view;
    const canvas = this.box.querySelector('canvas');
    if (mode === 'live' && canvas) canvas.addEventListener('pointerdown', hoverFirst, { capture: true });
    if (mode === 'poster') {
      // A still: no pointer reaches the view.
      this.box.style.pointerEvents = 'none';
    } else {
      this.box.style.pointerEvents = '';
    }
    try {
      await view.runAsync();
    } catch {
      throw new Refused('render_failed');
    }
    if (mode === 'poster') this.fit();
    // The drawn size, padding, axes and legends included (a facet or a
    // concatenation has no single width signal).
    return { width: Math.round(canvas?.offsetWidth ?? 0), height: Math.round(canvas?.offsetHeight ?? 0) };
  }

  /**
   * Scales a view larger than the poster down to fit it, and centres one
   * that does not fill it (a facet, or a view with discrete axes, keeps its
   * own size).
   */
  private fit(): void {
    const page = this.doc.documentElement;
    const canvas = this.box.querySelector('canvas');
    this.box.style.transform = '';
    if (!canvas) return;
    const width = Math.max(1, canvas.offsetWidth);
    const height = Math.max(1, canvas.offsetHeight);
    const scale = Math.min(1, page.clientWidth / width, page.clientHeight / height);
    const dx = Math.max(0, (page.clientWidth - width * scale) / 2);
    const dy = Math.max(0, (page.clientHeight - height * scale) / 2);
    this.box.style.transform = `translate(${dx.toFixed(1)}px, ${dy.toFixed(1)}px) scale(${scale.toFixed(4)})`;
  }

  clear(): void {
    this.view?.finalize();
    this.view = null;
    this.box.style.transform = '';
    this.box.replaceChildren();
  }

  /** The live view's signals and data, for tests and the brush check. */
  get current(): View | null {
    return this.view;
  }
}
