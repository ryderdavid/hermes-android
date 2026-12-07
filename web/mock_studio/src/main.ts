// Entry point. index.html is the live Studio (the trusted host WebView, over
// the bridge); poster.html is the gateway's headless poster page, which reads
// window.HERMES_MOCK_POSTER from poster-data.js beside it and has no bridge.
import { Bridge, HOST_OBJECT_NAME, type Host } from './bridge';
import { Overlay } from './overlay';
import { isView, Studio } from './studio';

declare global {
  interface Window {
    HERMES_MOCK_POSTER?: { tree?: unknown; rules?: unknown; pack?: unknown; state?: unknown; width_class?: unknown; theme?: unknown };
  }
}

function poster(doc: Document, studio: Studio): void {
  const data = doc.defaultView?.HERMES_MOCK_POSTER ?? {};
  const view = { pack: data.pack, state: data.state, widthClass: data.width_class, theme: data.theme ?? 'light' };
  if (!isView(view as never)) {
    doc.documentElement.setAttribute('data-poster', 'error');
    return;
  }
  try {
    studio.render(data.tree, data.rules);
    studio.setView(view as never);
    void studio.packLoaded().then(() => doc.documentElement.setAttribute('data-poster', 'ready'));
  } catch {
    doc.documentElement.setAttribute('data-poster', 'error');
  }
}

function live(doc: Document, studio: Studio): void {
  const win = doc.defaultView as (Window & Record<string, unknown>) | null;
  const host = win?.[HOST_OBJECT_NAME] as Host | undefined;
  const channel = new URLSearchParams(win?.location.search ?? '').get('channel');
  if (!host || !channel) return;
  const overlay = new Overlay(doc, studio);
  new Bridge(host, channel, studio, overlay).start();
  win?.addEventListener('resize', () => {
    studio.fit();
    overlay.layout();
  });
}

export function main(doc: Document): void {
  const container = doc.getElementById('studio');
  if (!container) return;
  const studio = new Studio(doc, container);
  if (doc.documentElement.hasAttribute('data-poster-page')) poster(doc, studio);
  else live(doc, studio);
}

if (typeof document !== 'undefined' && !(globalThis as Record<string, unknown>).__MOCK_STUDIO_TEST__) {
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => main(document));
  else main(document);
}
