// Entry point. index.html is the page the trusted host loads, for the live
// view in the workspace and for the inline poster: the app says which in
// each render message.
import { Bridge, HOST_OBJECT_NAME, type Host } from './bridge';
import { Chart } from './view';

export function main(doc: Document): void {
  const container = doc.getElementById('chart');
  const win = doc.defaultView as (Window & Record<string, unknown>) | null;
  const host = win?.[HOST_OBJECT_NAME] as Host | undefined;
  const channel = new URLSearchParams(win?.location.search ?? '').get('channel');
  if (!container || !host || !channel) return;
  new Bridge(host, channel, new Chart(doc, container)).start();
}

if (typeof document !== 'undefined' && !(globalThis as Record<string, unknown>).__VEGA_LITE_TEST__) {
  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', () => main(document));
  else main(document);
}
