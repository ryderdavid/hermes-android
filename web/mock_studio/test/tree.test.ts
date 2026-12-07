import { describe, expect, it } from 'vitest';
import { attributeAllowed, buildTree, safeUrl, SVG_NS, TreeRefused } from '../src/tree';

function build(nodes: unknown): HTMLElement {
  const parent = document.createElement('div');
  buildTree(document, parent, nodes);
  return parent;
}

describe('buildTree', () => {
  it('renders a text node containing markup as text', () => {
    const markup = '<img src=x onerror=alert(1)><script>alert(2)</script>';
    const parent = build([{ tag: 'p', attrs: { 'data-mid': 'p' }, children: [markup] }]);
    const p = parent.querySelector('p')!;
    expect(p.textContent).toBe(markup);
    expect(p.childElementCount).toBe(0);
    expect(parent.querySelector('img, script')).toBeNull();
  });

  it('builds SVG children in the SVG namespace with their case', () => {
    const parent = build([
      { tag: 'svg', ns: 'svg', attrs: { viewBox: '0 0 10 10', 'data-mid': 's' }, children: [
        { tag: 'rect', ns: 'svg', attrs: { width: '4', height: '4', 'data-mid': 'r' }, children: [] },
      ] },
    ]);
    const svg = parent.querySelector('svg')!;
    expect(svg.namespaceURI).toBe(SVG_NS);
    expect(svg.getAttribute('viewBox')).toBe('0 0 10 10');
    expect(svg.querySelector('rect')!.namespaceURI).toBe(SVG_NS);
  });

  it('drops event handlers, style, id and unsafe URLs', () => {
    const parent = build([
      { tag: 'a', attrs: { href: 'javascript:alert(1)', onclick: 'x()', style: 'color:red', id: 'i', 'data-mid': 'a' }, children: ['go'] },
      { tag: 'img', attrs: { src: 'https://example.com/a.png', alt: 'remote', 'data-mid': 'img' }, children: [] },
      { tag: 'a', attrs: { href: '#threads', 'data-mid': 'b' }, children: ['ok'] },
    ]);
    const [bad, , good] = Array.from(parent.children);
    expect(bad!.getAttributeNames().sort()).toEqual(['data-mid']);
    expect(parent.querySelector('img')!.hasAttribute('src')).toBe(false);
    expect(good!.getAttribute('href')).toBe('#threads');
  });

  it('refuses an element outside the allowlist and draws nothing', () => {
    const parent = document.createElement('div');
    expect(() => buildTree(document, parent, [{ tag: 'p', children: [{ tag: 'script', children: ['x'] }] }])).toThrow(TreeRefused);
    expect(() => buildTree(document, parent, [{ tag: 'iframe' }])).toThrow(TreeRefused);
    expect(parent.childNodes.length).toBe(0);
  });

  it('refuses a tree past the limits', () => {
    const many = Array.from({ length: 401 }, (_, i) => ({ tag: 'span', attrs: { 'data-mid': `s${i}` } }));
    expect(() => build(many)).toThrow(TreeRefused);
    let deep: unknown = { tag: 'div' };
    for (let i = 0; i < 33; i++) deep = { tag: 'div', children: [deep] };
    expect(() => build([deep])).toThrow(TreeRefused);
    expect(() => build(['x'.repeat(2001)])).toThrow(TreeRefused);
    expect(() => build({ tag: 'p' })).toThrow(TreeRefused);
  });

  it('keeps only data:image URLs other than SVG, and fragments', () => {
    expect(safeUrl('#a')).toBe(true);
    expect(safeUrl('data:image/png;base64,AAAA')).toBe(true);
    expect(safeUrl('data:image/svg+xml,<svg onload=x>')).toBe(false);
    expect(safeUrl('data:text/html,x')).toBe(false);
    expect(safeUrl('blob:x')).toBe(false);
    expect(attributeAllowed('div', false, 'data-state', 'populated')).toBe(true);
    expect(attributeAllowed('div', false, 'title', 'url(x)')).toBe(false);
  });
});
