// main.ts starts itself on load unless this flag is set.
(globalThis as Record<string, unknown>).__VEGA_LITE_TEST__ = true;
