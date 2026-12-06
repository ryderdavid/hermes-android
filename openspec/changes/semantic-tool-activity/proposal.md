# Proposal

## Why

Android tool rows often name the mechanism instead of the purpose; a tracker lookup can even read like an update. Self-improvement cards repeat “skill patched” without saying what Hermes learned. Both surfaces should lead with meaning and keep the receipts accessible.

## What Changes

- Keep the compact tool rows and existing detail sheet. Show one purpose-first line followed by the friendly tool name in muted parentheses: “Checking for an existing bug report (Terminal).” Tap for the exact tool, safe inputs, status and redacted receipt.
- Use an open book for reading a saved skill and an image magnifier for inspecting a screenshot. For multipurpose tools, select from a small action vocabulary; use the existing tool icon as fallback. Do not add a separate icon model call.
- Keep the improvement card in its existing transcript position. Collapse to “Improvement: Name your fork as the merge destination.” Expand for one or two sentences explaining the applied change and why, with the skill or memory receipt secondary.
- Preserve wording and icon choices after reopening. Use a bounded fast model only where needed, without delaying tool execution or the main reply. When evidence or enrichment is unavailable, show an honest fallback.

## Capabilities

### New Capabilities

None conceptually. The two deltas reuse the capability paths from the in-flight `tool-activity-rows` and `chat-review-and-compose` changes; neither path is archived in `openspec/specs/` at the planning base. Apply their prerequisite requirements first and reconcile overlapping requirements before archive.

### Modified Capabilities

- `chat-tool-activity`: purpose-first labels and action icons, with stable live/history presentation.
- `improvement-activity`: evidence-grounded headlines and explanations with durable identity and receipt-only fallback.

## Impact

Android activity rows, detail sheets, and improvement cards; the gateway live and history projections; background review publication. Track backend work with `hermes-agent-2m7` and `hermes-agent-bgs`. No transcript restyle, execution-policy change, historical model backfill, or rollout in this proposal.
