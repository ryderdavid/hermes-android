import { describe, expect, it } from 'vitest';
import { labelOf, Studio, type View } from '../src/studio';
import { container, fixture } from './helpers';

const view = (state: View['state'], extra: Partial<View> = {}): View => ({
  pack: 'android-m3e', state, widthClass: 'compact', theme: 'light', ...extra,
});

function studio(name: 'coordinator_threads' | 'astro_sequencer_hud' = 'coordinator_threads'): Studio {
  const s = new Studio(document, container());
  const { tree, rules } = fixture(name);
  s.render(tree, rules);
  return s;
}

describe('Studio', () => {
  it('draws the tree in a closed shadow root under the pack', () => {
    const s = studio();
    s.setView(view('populated', { pack: 'ios-26', theme: 'dark', widthClass: 'expanded' }));
    expect(s.frame.shadowRoot).toBeNull();
    expect(s.find('row_2')!.textContent).toContain('Ship the canvas size hint');
    expect(s.screen.getAttribute('data-pack')).toBe('ios-26');
    expect(s.screen.getAttribute('data-theme')).toBe('dark');
    expect(s.screen.getAttribute('data-width-class')).toBe('expanded');
  });

  it('filters parts by state, keeping chrome in every state', () => {
    const s = studio();
    s.setView(view('empty'));
    expect(s.screen.getAttribute('data-state')).toBe('empty');
    const mids = s.parts().map((p) => p.mid);
    expect(mids).toContain('title');
    expect(mids).toContain('empty_title');
    expect(mids).not.toContain('row_1');
    expect(mids).not.toContain('error_title');
    s.setView(view('error'));
    expect(s.parts().map((p) => p.mid)).toContain('error_body');
  });

  it('uses declared loading content when the mock has some', () => {
    const s = studio('coordinator_threads');
    s.setView(view('loading'));
    expect(s.derivedLoading).toBe(false);
    expect(s.screen.getAttribute('data-state')).toBe('loading');
    expect(s.screen.hasAttribute('data-derived-loading')).toBe(false);
  });

  it('derives loading skeletons from the populated content otherwise', () => {
    const s = new Studio(document, container());
    s.render([
      { tag: 'h1', attrs: { 'data-mid': 'title' }, children: ['Filter wheel'] },
      { tag: 'ul', attrs: { 'data-state': 'populated', 'data-mid': 'list' }, children: [
        { tag: 'li', attrs: { 'data-mid': 'row' }, children: ['H-alpha 7nm'] },
      ] },
      { tag: 'p', attrs: { 'data-state': 'empty', 'data-mid': 'empty' }, children: ['Nothing'] },
    ], []);
    s.setView(view('loading'));
    expect(s.derivedLoading).toBe(true);
    expect(s.screen.getAttribute('data-state')).toBe('populated');
    expect(s.screen.hasAttribute('data-derived-loading')).toBe(true);
    expect(s.find('row')!.hasAttribute('data-pk-skeleton')).toBe(true);
    expect(s.find('title')!.hasAttribute('data-pk-skeleton')).toBe(false);
    s.setView(view('populated'));
    expect(s.screen.hasAttribute('data-derived-loading')).toBe(false);
  });

  it('keeps the old mock when a new tree is refused', () => {
    const s = studio();
    expect(() => s.render([{ tag: 'script', children: ['x'] }], [])).toThrow();
    expect(s.find('row_1')).not.toBeNull();
  });

  it('labels a part by its text, else its accessible name, clipped to 200', () => {
    const s = studio();
    expect(labelOf(s.find('search_button')!)).toBe('Search threads');
    const long = document.createElement('p');
    long.textContent = 'x'.repeat(300);
    expect(labelOf(long)).toHaveLength(200);
  });

  it('finds the nearest part of a tap, only inside the mock', () => {
    const s = studio();
    const icon = s.find('row_1_icon')!;
    expect(s.partAt(icon)!.getAttribute('data-mid')).toBe('row_1_icon');
    expect(s.partAt(s.find('row_1_title')!.firstChild)!.getAttribute('data-mid')).toBe('row_1_title');
    expect(s.partAt(document.body)).toBeNull();
    expect(s.find('bad id"]')).toBeNull();
  });
});
