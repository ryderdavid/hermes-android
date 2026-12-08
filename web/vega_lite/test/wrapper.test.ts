import { describe, expect, it } from 'vitest';
import { isSingleView, parseTheme, parseWrapper, Refused } from '../src/wrapper';

const spec = { data: { values: [{ url: 'https://example.com/is/just/text', y: 1 }] }, mark: 'point' };
const ok = { provenance: 'measured', unit: 'ms', as_of: '2026-12-07', spec };

function code(f: () => unknown): string | undefined {
  try {
    f();
  } catch (e) {
    return e instanceof Refused ? e.code : 'other';
  }
  return undefined;
}

describe('parseWrapper', () => {
  it('takes a wrapper whose inline rows hold a url field', () => {
    expect(parseWrapper(ok).spec).toBe(spec);
  });
  it('wants provenance, unit and as_of', () => {
    expect(code(() => parseWrapper({ ...ok, provenance: 'guessed' }))).toBe('missing_provenance');
    expect(code(() => parseWrapper({ ...ok, unit: '' }))).toBe('missing_provenance');
    expect(code(() => parseWrapper({ ...ok, as_of: 'x'.repeat(41) }))).toBe('missing_provenance');
    expect(code(() => parseWrapper({ ...ok, spec: [] }))).toBe('invalid_spec');
  });
  it('refuses anything that would load or leave the view', () => {
    expect(code(() => parseWrapper({ ...ok, spec: { data: { url: 'x.csv' }, mark: 'point' } }))).toBe('remote_data');
    expect(code(() => parseWrapper({ ...ok, spec: { mark: 'point', transform: [{ lookup: 'a', from: { data: { url: 'y' } } }] } }))).toBe('remote_data');
    expect(code(() => parseWrapper({ ...ok, spec: { mark: 'point', encoding: { href: { field: 'a' } } } }))).toBe('remote_data');
    expect(code(() => parseWrapper({ ...ok, spec: { mark: 'point', usermeta: {} } }))).toBe('outside_view');
    expect(code(() => parseWrapper({ ...ok, spec: JSON.parse('{"mark":"point","__proto__":{}}') }))).toBe('invalid_spec');
  });
});

describe('parseTheme', () => {
  it('takes the app config and refuses a url in it', () => {
    expect(parseTheme({ dark: true, config: { background: '#000000' } }).dark).toBe(true);
    expect(code(() => parseTheme({ config: { url: 'x' } }))).toBe('bad_theme');
    expect(code(() => parseTheme({}))).toBe('bad_theme');
  });
});

describe('isSingleView', () => {
  it('is a mark or a layer, not a facet or concat', () => {
    expect(isSingleView({ mark: 'bar' })).toBe(true);
    expect(isSingleView({ layer: [] })).toBe(true);
    expect(isSingleView({ facet: {}, spec: { mark: 'bar' } })).toBe(false);
    expect(isSingleView({ vconcat: [] })).toBe(false);
  });
});
