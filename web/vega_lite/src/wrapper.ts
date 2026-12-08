// The Hermes wrapper of a Vega-Lite view, {provenance, unit, as_of, spec}
// (openspec hermes-catalog-v1-1, C3-D9a), and the theme the app sends with
// it. Checked again here although the gateway checked the spec: the page
// draws only inline data, whatever arrives.

export type Provenance = 'measured' | 'estimated' | 'illustrative';

export type Wrapper = {
  provenance: Provenance;
  unit: string;
  as_of: string;
  spec: Record<string, unknown>;
};

/**
 * The Hermes theme: the app's light, dark or pure-black look as a Vega-Lite
 * config, built by the app from its colour scheme, series palette and text
 * styles (CONTRACT.md, "Theme"). It is the base of every view; the spec's
 * own config and explicit colours win over it.
 */
export type Theme = {
  dark: boolean;
  config: Record<string, unknown>;
};

const PROVENANCE = new Set(['measured', 'estimated', 'illustrative']);
const MAX_DEPTH = 32;

/** Why a wrapper or theme was refused, sent back as the error code. */
export class Refused extends Error {
  constructor(readonly code: string) {
    super(code);
  }
}

function isObject(value: unknown): value is Record<string, unknown> {
  return value !== null && typeof value === 'object' && !Array.isArray(value);
}

/**
 * Throws [Refused] `remote_data` for a `url` (data, lookup or image) or an
 * `href` anywhere outside the inline rows, `outside_view` for `usermeta`,
 * and `invalid_spec` for a prototype key or nesting deeper than the
 * gateway allows. The loader refuses every load as well.
 */
function walk(value: unknown, depth: number): void {
  if (depth > MAX_DEPTH) throw new Refused('invalid_spec');
  if (Array.isArray(value)) {
    for (const item of value) walk(item, depth + 1);
    return;
  }
  if (!isObject(value)) return;
  for (const key of Object.keys(value)) {
    if (key === '__proto__' || key === 'constructor' || key === 'prototype') throw new Refused('invalid_spec');
    if (key === 'url' || key === 'href') throw new Refused('remote_data');
    if (key === 'usermeta') throw new Refused('outside_view');
    // Inline rows may have a field named url: they are data, never loaded.
    if (key === 'values' || key === 'datasets') continue;
    walk(value[key], depth + 1);
  }
}

export function parseWrapper(raw: unknown): Wrapper {
  if (!isObject(raw)) throw new Refused('bad_payload');
  const { provenance, unit, as_of: asOf, spec } = raw;
  if (typeof provenance !== 'string' || !PROVENANCE.has(provenance)) throw new Refused('missing_provenance');
  if (typeof unit !== 'string' || !unit || unit.length > 24) throw new Refused('missing_provenance');
  if (typeof asOf !== 'string' || !asOf || asOf.length > 40) throw new Refused('missing_provenance');
  if (!isObject(spec)) throw new Refused('invalid_spec');
  walk(spec, 0);
  return { provenance: provenance as Provenance, unit, as_of: asOf, spec };
}

export function parseTheme(raw: unknown): Theme {
  if (!isObject(raw) || !isObject(raw.config)) throw new Refused('bad_theme');
  try {
    walk(raw.config, 0);
  } catch {
    throw new Refused('bad_theme');
  }
  return { dark: raw.dark === true, config: raw.config };
}

/**
 * A single view (one mark or a layer) can fill the page's width; a facet,
 * repeat or concatenation keeps its own size.
 */
export function isSingleView(spec: Record<string, unknown>): boolean {
  if (['facet', 'repeat', 'concat', 'hconcat', 'vconcat'].some((key) => key in spec)) return false;
  return 'mark' in spec || 'layer' in spec;
}
