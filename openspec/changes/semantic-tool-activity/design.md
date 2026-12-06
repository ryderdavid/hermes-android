# Design

## Context

Android's `activity_row.dart` maps activity to tool-class icons and formats summaries derived from tool arguments. Gateway live tool progress and stored history take different paths; stored tool results need to be joined to the assistant call by ID. The background review publisher in `agent/background_review.py` renders verified action receipts, not the meaning of each change. Build on the existing `tool-activity-rows` and `chat-review-and-compose` requirements; do not replace their ordering, folding or disclosure behavior.

## Goals / Non-Goals

**Goals:** Make purpose and learned behavior readable at a glance, preserve receipts and native spacing, and keep live and reopened presentation consistent.

**Non-Goals:** No new scheduler, new execution permissions, row redesign, historical backfill, or separate model call for choosing icons.

## Decisions

1. **Backend supplies optional display metadata.** Present a deterministic, safe label immediately when possible. For ambiguous multipurpose calls, a bounded, batched fast model may refine the purpose using minimal redacted context and return an allowlisted action category in the same response. Tool dispatch and the main turn never wait; no fallback to the main model. Keep the result and execution state authoritative independently of label generation. Match and persist accepted enrichment by conversation and stable tool call ID; expose the same value in live updates and reopened history. Preserve existing fallback fields for older clients.
2. **Android chooses native glyphs from action categories.** Map `skill_view` to an open book and `vision_analyze` to an image magnifier. A tracker lookup can use a search icon and filing a bug a bug-report icon when the action is established. Reuse the chat icon picker's allowlist pattern, not its topic catalog or separate inference loop. Unknown categories keep the existing tool-class icon. Keep the present row geometry, status treatment and detail sheet. Use a friendly tool name in muted parentheses; reserve raw identifiers for details.
3. **The review publisher owns the lesson.** Collect bounded, redacted evidence of applied skill or memory changes from the successful review operations, not merely proposed arguments or the reviewer's final reply. On the background path, use the configured fast route to produce a short headline and one or two sentences on what changed and why. Save a single display record with stable review identity, original transcript position, lesson and receipt before notifying clients. Unavailable, invalid or unsafe enrichment leaves a single truthful receipt. Do not incur a model call on an empty review.

## Risks / Trade-offs

Inferred purpose can be wrong: constrain it to confirmed inputs and treat inferred text as display only. A late update can duplicate or reorder a row: merge by identity and never move its anchor. Redact before sending to a model or showing receipts; do not send the whole chat, raw logs or sensitive arguments. Test existing clients with optional fields absent or ignored. Compact labels can truncate on narrow screens; the existing detail sheet must retain the full accessible label and receipt.
