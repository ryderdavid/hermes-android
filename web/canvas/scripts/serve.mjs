// A tiny static server for the dev harness against the BUILT bundle:
//   /canvas/*   -> ../../assets/canvas (what the app ships)
//   /dev/*      -> dev (the harness, not shipped)
//   /fixtures/* -> fixtures
// Usage: node scripts/serve.mjs [port]   then open /dev/host.html?src=/canvas/index.html
import { createReadStream, existsSync, statSync } from 'node:fs';
import { createServer } from 'node:http';
import { dirname, extname, join, normalize, resolve, sep } from 'node:path';
import { fileURLToPath } from 'node:url';
import { CONTENT_SECURITY_POLICY } from './bundle-allowlist.mjs';

const here = dirname(fileURLToPath(import.meta.url));
const roots = {
  canvas: resolve(here, '../../../assets/canvas'),
  dev: resolve(here, '../dev'),
  fixtures: resolve(here, '../fixtures'),
};
const types = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.md': 'text/plain; charset=utf-8',
  '.txt': 'text/plain; charset=utf-8',
};
const port = Number(process.argv[2] ?? 5197);

createServer((req, res) => {
  const path = decodeURIComponent(new URL(req.url ?? '/', 'http://x').pathname);
  const [, top, ...rest] = path.split('/');
  const root = roots[top];
  const file = root ? normalize(join(root, rest.join('/'))) : '';
  if (!root || !(file === root || file.startsWith(root + sep)) || !existsSync(file) || !statSync(file).isFile()) {
    res.writeHead(404).end('not found');
    return;
  }
  const headers = { 'content-type': types[extname(file)] ?? 'application/octet-stream', 'cache-control': 'no-store' };
  // The app's host sends the policy as a response header too; do the same here.
  if (top === 'canvas') headers['content-security-policy'] = CONTENT_SECURITY_POLICY;
  res.writeHead(200, headers);
  createReadStream(file).pipe(res);
}).listen(port, '127.0.0.1', () => console.log(`http://127.0.0.1:${port}/dev/host.html?src=/canvas/index.html`));
