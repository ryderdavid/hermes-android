// Applies the gateway's rule list through CSSOM (design MS1; spike 3.1).
// Preferred: one constructed CSSStyleSheet adopted by the shadow root, built
// rule by rule: insertRule with an empty block for the selector, then each
// declaration through the rule's style object, so no declaration text is
// parsed. Fallback, where constructed sheets are missing: per-element
// style.setProperty on the elements each selector matches now.

export type MockRule = { selector: string; declarations: [string, string][] };

const PROPERTY = /^-?[a-z][a-z-]{0,63}$/;

/** A declaration the page refuses even if the gateway let it through. */
export function declarationAllowed(name: string, value: string): boolean {
  if (!PROPERTY.test(name)) return false;
  if (value.length > 2000) return false;
  const v = value.toLowerCase();
  if (/expression\s*\(|javascript:|@import|behavior|-moz-binding|image-set\s*\(/.test(v)) return false;
  for (const match of v.matchAll(/url\s*\(\s*['"]?([^'")\s]*)/g)) {
    if (!(match[1] ?? '').startsWith('data:image/')) return false;
  }
  for (const match of v.matchAll(/var\(\s*(--[a-z0-9_-]*)/g)) {
    if (!(match[1] ?? '').startsWith('--pk-')) return false;
  }
  return true;
}

function split(value: string): [string, string] {
  const important = /\s*!important\s*$/i;
  return important.test(value) ? [value.replace(important, ''), 'important'] : [value, ''];
}

function validRules(rules: unknown): MockRule[] {
  if (!Array.isArray(rules)) return [];
  return rules.filter(
    (r): r is MockRule =>
      !!r && typeof r === 'object' && typeof r.selector === 'string' && r.selector.length <= 300 &&
      !/[{}<]/.test(r.selector) && Array.isArray(r.declarations),
  );
}

export type Applied = { path: 'adopted' | 'inline'; rules: number; skipped: number };

/**
 * Applies [rules] to the mock in [root] (a shadow root whose sheets are the
 * pack links), replacing any rules applied before. [scope] is the element the
 * fallback queries under.
 */
export function applyRules(root: ShadowRoot, scope: Element, rules: unknown, forceInline = false): Applied {
  const list = validRules(rules);
  let skipped = 0;
  const win = root.ownerDocument.defaultView as (Window & typeof globalThis) | null;
  const Sheet = win?.CSSStyleSheet;
  if (!forceInline && Sheet && 'adoptedStyleSheets' in root) {
    try {
      const sheet = new Sheet();
      for (const rule of list) {
        let index: number;
        try {
          index = sheet.insertRule(`${rule.selector} {}`, sheet.cssRules.length);
        } catch {
          skipped++;
          continue;
        }
        const style = (sheet.cssRules[index] as CSSStyleRule).style;
        for (const [name, raw] of rule.declarations) {
          if (typeof name !== 'string' || typeof raw !== 'string' || !declarationAllowed(name, raw)) {
            skipped++;
            continue;
          }
          const [value, priority] = split(raw);
          style.setProperty(name, value, priority);
        }
      }
      root.adoptedStyleSheets = [sheet];
      return { path: 'adopted', rules: list.length, skipped };
    } catch {
      // Constructed sheets refused here: fall through to inline styles.
    }
  }
  for (const rule of list) {
    let matches: Element[];
    try {
      matches = Array.from(scope.querySelectorAll(rule.selector));
    } catch {
      skipped++;
      continue;
    }
    for (const element of matches) {
      const style = (element as HTMLElement).style;
      if (!style) continue;
      for (const [name, raw] of rule.declarations) {
        if (typeof name !== 'string' || typeof raw !== 'string' || !declarationAllowed(name, raw)) continue;
        const [value, priority] = split(raw);
        style.setProperty(name, value, priority);
      }
    }
  }
  return { path: 'inline', rules: list.length, skipped };
}
