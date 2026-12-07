// Desktop evidence for the 3.1 spike: serves assets/trusted_host_test with the
// trusted host's exact response CSP and runs cssom_spike.html in Chromium with
// a stand-in bridge. The device run is the instrumentation test.
import { createServer } from 'node:http';
import { readFileSync } from 'node:fs';
import { dirname, resolve, extname } from 'node:path';
import { fileURLToPath } from 'node:url';
import { chromium } from '@playwright/test';

const here = dirname(fileURLToPath(import.meta.url));
const root = resolve(here, '../../../assets/trusted_host_test');
const kt = readFileSync(resolve(here, '../../../android/app/src/main/kotlin/com/hermesagent/hermes_android/trustedhost/TrustedHostWebView.kt'), 'utf8');
const csp = [...kt.match(/const val RESPONSE_CSP =([\s\S]*?)\n\n/)[1].matchAll(/"([^"]*)"/g)].map((m) => m[1]).join('');
const types = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css' };
const server = createServer((req, res) => {
  const path = new URL(req.url, 'http://x').pathname.slice(1);
  try {
    const body = readFileSync(resolve(root, path));
    res.writeHead(200, { 'Content-Type': types[extname(path)] ?? 'application/octet-stream', 'Content-Security-Policy': csp });
    res.end(body);
  } catch { res.writeHead(403); res.end(); }
}).listen(0, '127.0.0.1');
await new Promise((r) => server.once('listening', r));
const browser = await chromium.launch();
const page = await browser.newPage();
const reports = {};
let done;
const finished = new Promise((r) => (done = r));
await page.exposeFunction('__report', (json) => {
  const m = JSON.parse(json);
  if (m.type !== 'error') return;
  const r = JSON.parse(m.message);
  reports[r.attempt] = `${r.outcome} (${r.detail})`;
  if (r.attempt === 'done') done();
});
await page.addInitScript(() => { window.hermesCanvasHost = { postMessage: (s) => window.__report(s) }; });
await page.goto(`http://127.0.0.1:${server.address().port}/cssom_spike.html?channel=spike`);
await Promise.race([finished, new Promise((r) => setTimeout(r, 10000))]);
console.log(`CSP: ${csp}\nChromium ${browser.version()}`);
for (const [k, v] of Object.entries(reports)) console.log(`${k}: ${v}`);
await browser.close();
server.close();
