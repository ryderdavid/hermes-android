/**
 * A cross-filter: brushing the top chart (the default interval, driven by
 * pointer events, so a finger brushes too) filters the bars below.
 */
export const CROSS = {
  provenance: 'measured',
  unit: 'ms',
  as_of: '2026-12-07T14:02:00Z',
  spec: {
    data: {
      values: Array.from({ length: 40 }, (_, i) => ({ t: i, ms: 20 + ((i * 37) % 50), suite: ['parse', 'render', 'sync'][i % 3] })),
    },
    vconcat: [
      {
        width: 300,
        height: 120,
        mark: 'point',
        params: [{ name: 'span', select: { type: 'interval', encodings: ['x'] } }],
        encoding: { x: { field: 't', type: 'quantitative' }, y: { field: 'ms', type: 'quantitative' } },
      },
      {
        width: 300,
        height: 80,
        mark: 'bar',
        transform: [{ filter: { param: 'span' } }],
        encoding: { x: { field: 'suite', type: 'nominal' }, y: { aggregate: 'count', type: 'quantitative' } },
      },
    ],
  },
};

/** The weekly numbers the native Chart golden also draws. */
export const SIMPLE = {
  provenance: 'measured',
  unit: 'ms',
  as_of: '2026-12-07T14:02:00Z',
  spec: {
    data: {
      values: [
        { week: 1, ms: 120, suite: 'render' },
        { week: 2, ms: 112, suite: 'render' },
        { week: 3, ms: 104, suite: 'render' },
        { week: 4, ms: 98, suite: 'render' },
        { week: 1, ms: 80, suite: 'sync' },
        { week: 2, ms: 76, suite: 'sync' },
        { week: 3, ms: 71, suite: 'sync' },
        { week: 4, ms: 69, suite: 'sync' },
      ],
    },
    mark: 'line',
    encoding: {
      x: { field: 'week', type: 'quantitative' },
      y: { field: 'ms', type: 'quantitative' },
      color: { field: 'suite', type: 'nominal' },
    },
  },
};
