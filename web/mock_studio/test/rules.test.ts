import { describe, expect, it } from 'vitest';
import { applyRules, declarationAllowed } from '../src/rules';

describe('declarationAllowed', () => {
  it('allows layout and pack variables', () => {
    expect(declarationAllowed('gap', 'var(--pk-space-3)')).toBe(true);
    expect(declarationAllowed('background-color', '#e0892f')).toBe(true);
  });
  it('refuses loading, evaluating and foreign variables', () => {
    expect(declarationAllowed('background', 'url(https://example.com/x.png)')).toBe(false);
    expect(declarationAllowed('background', 'url("data:image/png;base64,AA")')).toBe(true);
    expect(declarationAllowed('width', 'expression(alert(1))')).toBe(false);
    expect(declarationAllowed('color', 'var(--evil)')).toBe(false);
    expect(declarationAllowed('--pk-primary', 'red')).toBe(false);
    expect(declarationAllowed('color;x', 'red')).toBe(false);
  });
});

describe('applyRules', () => {
  function shadow(): { root: ShadowRoot; scope: HTMLElement; row: HTMLElement } {
    const host = document.createElement('div');
    document.body.appendChild(host);
    const root = host.attachShadow({ mode: 'closed' });
    const scope = document.createElement('mock-screen');
    const row = document.createElement('li');
    row.className = 'pk-row';
    scope.appendChild(row);
    root.appendChild(scope);
    return { root, scope, row };
  }

  it('falls back to per-element setProperty', () => {
    const { root, scope, row } = shadow();
    const applied = applyRules(root, scope, [
      { selector: '.pk-row', declarations: [['gap', '12px'], ['color', 'var(--evil)'], ['margin-top', '4px !important']] },
      { selector: '::bad((', declarations: [['color', 'red']] },
    ], true);
    expect(applied.path).toBe('inline');
    expect(row.style.getPropertyValue('gap')).toBe('12px');
    expect(row.style.getPropertyValue('color')).toBe('');
    expect(row.style.getPropertyPriority('margin-top')).toBe('important');
    expect(applied.skipped).toBe(1);
  });

  it('ignores malformed rule lists', () => {
    const { root, scope } = shadow();
    expect(applyRules(root, scope, 'not a list', true).rules).toBe(0);
    expect(applyRules(root, scope, [{ selector: 'p{} body', declarations: [] }], true).rules).toBe(0);
  });
});
