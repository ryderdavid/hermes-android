// Page goldens (tasks 3.3): the crafted fixtures in each pack at compact and
// expanded width, light and dark, drawn by the poster page exactly as the
// gateway's poster worker draws them. Update with `npx playwright test
// --update-snapshots` after an intended pack change.
import { expect, test } from '@playwright/test';
import { ORIGIN, fixture, serveBundle } from './serve';

const PACKS = ['android-m3e', 'ios-26', 'macos-26', 'web-saas'];
const WIDTHS = { compact: 412, expanded: 1024 } as const;

for (const name of ['coordinator_threads', 'astro_sequencer_hud']) {
  for (const pack of PACKS) {
    for (const [widthClass, width] of Object.entries(WIDTHS)) {
      for (const theme of ['light', 'dark']) {
        test(`${name} ${pack} ${widthClass} ${theme}`, async ({ page }) => {
          const errors: string[] = [];
          page.on('console', (m) => m.type() === 'error' && !m.text().includes("directive 'webrtc'") && errors.push(m.text()));
          await page.setViewportSize({ width, height: 892 });
          const refused = await serveBundle(page, { ...fixture(name), pack, state: 'populated', width_class: widthClass, theme });
          await page.goto(`${ORIGIN}/mock_studio/poster.html`);
          await expect(page.locator('html')).toHaveAttribute('data-poster', 'ready');
          await expect(page).toHaveScreenshot(`${name}-${pack}-${widthClass}-${theme}.png`);
          expect(refused).toEqual([]);
          expect(errors).toEqual([]);
        });
      }
    }
  }
}
