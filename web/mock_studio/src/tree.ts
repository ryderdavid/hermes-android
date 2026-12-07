// Builds the gateway's sanitized node tree into DOM (openspec mock-studio
// design MS1). Element and attribute APIs only: no string ever reaches a
// markup sink. The gateway already applied the allowlists (docs/ui-surfaces.md
// M3); the same rules are applied again here so a mistake there cannot turn
// into script or a fetch in the page.

export const SVG_NS = 'http://www.w3.org/2000/svg';

export type MockElement = {
  tag: string;
  attrs?: Record<string, string>;
  children?: MockNode[];
  ns?: 'svg';
};
export type MockNode = MockElement | string;

const HTML_TAGS = new Set(
  ('a abbr article aside b blockquote br button caption code col colgroup dd del details dfn div dl dt em ' +
    'fieldset figcaption figure footer h1 h2 h3 h4 h5 h6 header hr i img input ins kbd label legend li main ' +
    'mark meter nav ol optgroup option output p pre progress q s samp section select small span strong sub ' +
    'summary sup table tbody td textarea tfoot th thead time tr u ul var wbr').split(' '),
);
const SVG_TAGS = new Set('svg g path rect circle ellipse line polyline polygon text tspan a'.split(' '));
const GLOBAL_ATTRS = new Set(['class', 'role', 'title', 'lang', 'dir']);
const DATA_ATTR = /^data-[a-z0-9][a-z0-9._-]{0,47}$/;
const ARIA_ATTR = /^aria-[a-z]{2,24}$/;
const ELEMENT_ATTRS: Record<string, string[]> = {
  a: ['href'],
  img: ['src', 'alt', 'width', 'height'],
  time: ['datetime'],
  del: ['datetime'],
  ins: ['datetime'],
  button: ['type', 'disabled', 'value'],
  input: ['type', 'value', 'placeholder', 'checked', 'disabled', 'readonly', 'min', 'max', 'step', 'size', 'maxlength', 'name'],
  textarea: ['rows', 'cols', 'placeholder', 'disabled', 'readonly', 'maxlength', 'name'],
  select: ['disabled', 'multiple', 'size', 'name'],
  option: ['value', 'selected', 'disabled', 'label'],
  optgroup: ['label', 'disabled'],
  fieldset: ['disabled'],
  meter: ['value', 'min', 'max', 'low', 'high', 'optimum'],
  progress: ['value', 'max'],
  ol: ['start', 'reversed', 'type'],
  li: ['value'],
  td: ['colspan', 'rowspan'],
  th: ['colspan', 'rowspan', 'scope', 'abbr'],
  col: ['span'],
  colgroup: ['span'],
  details: ['open'],
};
const SVG_PRESENTATION = [
  'fill', 'stroke', 'stroke-width', 'stroke-linecap', 'stroke-linejoin', 'stroke-dasharray', 'stroke-dashoffset',
  'stroke-opacity', 'fill-opacity', 'fill-rule', 'opacity', 'transform', 'vector-effect',
];
const SVG_ATTRS: Record<string, string[]> = {
  svg: ['viewBox', 'width', 'height', 'preserveAspectRatio'],
  g: [],
  path: ['d', 'pathLength'],
  rect: ['x', 'y', 'width', 'height', 'rx', 'ry'],
  circle: ['cx', 'cy', 'r'],
  ellipse: ['cx', 'cy', 'rx', 'ry'],
  line: ['x1', 'y1', 'x2', 'y2'],
  polyline: ['points'],
  polygon: ['points'],
  text: ['x', 'y', 'dx', 'dy', 'text-anchor', 'dominant-baseline', 'font-size', 'font-weight'],
  tspan: ['x', 'y', 'dx', 'dy', 'text-anchor', 'dominant-baseline', 'font-size', 'font-weight'],
  a: ['href'],
};
const URL_ATTRS = new Set(['href', 'src']);
const MAX_ELEMENTS = 400;
const MAX_DEPTH = 32;
const MAX_TEXT = 2000;

/** Whether an attribute value that names a URL may stay: `#fragment` or a `data:image/` URL. */
export function safeUrl(value: string): boolean {
  const v = value.trim().toLowerCase();
  return /^#[\w-]*$/.test(v) || (v.startsWith('data:image/') && !v.startsWith('data:image/svg'));
}

export function attributeAllowed(tag: string, svg: boolean, name: string, value: string): boolean {
  if (name.startsWith('on') || name === 'style' || name === 'id') return false;
  const allowed =
    GLOBAL_ATTRS.has(name) ||
    DATA_ATTR.test(name) ||
    ARIA_ATTR.test(name) ||
    (svg ? [...(SVG_ATTRS[tag] ?? []), ...SVG_PRESENTATION] : ELEMENT_ATTRS[tag] ?? []).includes(name);
  if (!allowed) return false;
  if (URL_ATTRS.has(name)) return safeUrl(value);
  return !/url\s*\(|javascript:/i.test(value);
}

export class TreeRefused extends Error {}

/**
 * Appends [nodes] to [parent]. An element outside the allowlist, or a tree
 * past the gateway's limits, refuses the whole tree: nothing partial is drawn.
 */
export function buildTree(doc: Document, parent: Node, nodes: unknown): number {
  if (!Array.isArray(nodes)) throw new TreeRefused('tree is not a list');
  const fragment = doc.createDocumentFragment();
  const counter = { elements: 0 };
  for (const node of nodes) fragment.appendChild(buildNode(doc, node, false, 1, counter));
  parent.appendChild(fragment);
  return counter.elements;
}

function buildNode(doc: Document, node: unknown, inSvg: boolean, depth: number, counter: { elements: number }): Node {
  if (typeof node === 'string') {
    if (node.length > MAX_TEXT) throw new TreeRefused('text too long');
    return doc.createTextNode(node);
  }
  if (!node || typeof node !== 'object' || Array.isArray(node)) throw new TreeRefused('not a node');
  const { tag, attrs, children, ns } = node as MockElement;
  if (typeof tag !== 'string') throw new TreeRefused('no tag');
  if (depth > MAX_DEPTH) throw new TreeRefused('too deep');
  if (++counter.elements > MAX_ELEMENTS) throw new TreeRefused('too many elements');
  const svg = ns === 'svg' || (tag === 'svg' && !inSvg);
  if (svg ? !SVG_TAGS.has(tag) : !HTML_TAGS.has(tag) || tag === 'svg') {
    if (!(tag === 'svg' && svg)) throw new TreeRefused(`element ${tag}`);
  }
  const element = svg ? doc.createElementNS(SVG_NS, tag) : doc.createElement(tag);
  if (attrs && typeof attrs === 'object') {
    for (const [name, value] of Object.entries(attrs)) {
      if (typeof value !== 'string') continue;
      if (!attributeAllowed(tag, svg, name, value)) continue;
      element.setAttribute(name, value);
    }
  }
  if (Array.isArray(children)) {
    for (const child of children) element.appendChild(buildNode(doc, child, svg, depth + 1, counter));
  }
  return element;
}
