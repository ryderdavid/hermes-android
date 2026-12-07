// main.ts starts itself on load unless this flag is set.
(globalThis as Record<string, unknown>).__MOCK_STUDIO_TEST__ = true;
