import { defineConfig } from '@playwright/test';

// Live-page and poster checks against the built bundle in assets/vega_lite
// (run ./build.sh first). Pages are served from the trusted host's origin
// with its response CSP by request routing; nothing is fetched from the
// network. Uses an already-installed Chromium; it downloads nothing.
export default defineConfig({
  testDir: 'e2e',
  timeout: 30000,
  fullyParallel: false,
  workers: 1,
  reporter: 'list',
  use: { viewport: { width: 412, height: 600 }, deviceScaleFactor: 1, hasTouch: true },
});
