# Tasks

## 1. Gateway tool activity (`hermes-agent-2m7`)

- [ ] 1.1 Add optional purpose and action category metadata to the live and history projections. Produce honest deterministic fallbacks; persist enrichment by conversation and call ID without changing tool execution or receipts.
- [ ] 1.2 Add redacted, bounded fast enrichment for ambiguous calls. Test lookup versus filing, failure versus success, invalid output, unavailable model, and live/history identity.

## 2. Background review publication (`hermes-agent-bgs`)

- [ ] 2.1 Capture minimal verified before/after evidence for applied skill and memory changes. Generate and persist a headline and short explanation with a stable review ID and original position; emit one receipt-only fallback if needed.
- [ ] 2.2 Test successful learning, staged/failed/rolled-back changes, timeout, same-text distinct reviews, replay without regeneration, and legacy receipt-only events.

## 3. Android presentation and acceptance

- [ ] 3.1 Reuse the existing tool row and detail sheet; add purpose-first text, localized tool suffixes, and the action icon allowlist. Preserve row geometry, grouping, accessibility, and authoritative status.
- [ ] 3.2 Render the improvement headline and expandable explanation in the existing card, preserving chronological placement and legacy fallback.
- [ ] 3.3 Reconcile the in-flight `tool-activity-rows` and `chat-review-and-compose` deltas before archive. Exercise both surfaces over an isolated gateway connection: compare live/reopened wording, icons, receipts, order, and deduplication. Verify cover and unfolded widths, large text, and old gateway compatibility; do not infer device verification from a browser mock.
