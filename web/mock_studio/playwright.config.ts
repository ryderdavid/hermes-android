import { defineConfig } from '@playwright/test';

// Page goldens and live-page checks against the built bundle in
// assets/mock_studio (run ./build.sh first). Pages are served from the
// trusted host's origin with its response CSP by request routing; nothing
// is fetched from the network. Uses an already-installed Chromium.
export default defineConfig({
  testDir: 'e2e',
  timeout: 30000,
  fullyParallel: false,
  workers: 1,
  reporter: 'list',
  snapshotPathTemplate: 'e2e/goldens/{arg}{ext}',
  expect: { toHaveScreenshot: { maxDiffPixelRatio: 0.001, animations: 'disabled' } },
  use: { viewport: { width: 1024, height: 892 }, deviceScaleFactor: 1 },
});
