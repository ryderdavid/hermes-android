import { defineConfig } from '@playwright/test';

// Runs the dev harness against the built bundle in assets/canvas.
// Run ./build.sh first. Uses an already-installed Chromium; it downloads nothing.
export default defineConfig({
  testDir: 'e2e',
  timeout: 30000,
  fullyParallel: false,
  workers: 1,
  reporter: 'list',
  use: {
    baseURL: 'http://127.0.0.1:5197',
    viewport: { width: 1100, height: 800 },
    hasTouch: true,
  },
  webServer: {
    command: 'node scripts/serve.mjs 5197',
    url: 'http://127.0.0.1:5197/dev/host.html',
    reuseExistingServer: false,
  },
});
