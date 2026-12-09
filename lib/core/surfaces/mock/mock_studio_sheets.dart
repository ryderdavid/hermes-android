import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import 'mock_comments.dart';
import 'mock_studio_session.dart' show MockPart;
import 'mock_wire.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The comment box (design MS7): the part's label, a text field (1 to 1000
/// characters) and the "Send now" checkbox; the confirm button reads "Send"
/// when it is checked and "Add" when it is not. Shown in a bottom sheet
/// below 840dp and as a card beside the part at 840dp and wider.
class MockCommentBox extends StatefulWidget {
  const MockCommentBox({
    required this.label,
    required this.sendNow,
    required this.onCancel,
    required this.onConfirm,
    this.initialText = '',
    super.key,
  });

  final String label;
  final bool sendNow;
  final String initialText;
  final VoidCallback onCancel;
  final void Function(String text, bool sendNow) onConfirm;

  @override
  State<MockCommentBox> createState() => _MockCommentBoxState();
}

class _MockCommentBoxState extends State<MockCommentBox> {
  late final TextEditingController _text = TextEditingController(
    text: widget.initialText,
  );
  late bool _sendNow = widget.sendNow;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  bool get _valid =>
      _text.text.trim().isNotEmpty &&
      _text.text.trim().length <= mockMaxCommentChars;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      key: const Key('mock-comment-box'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          header: true,
          child: Text(
            widget.label,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium,
          ),
        ),
        const SizedBox(height: HermesSpacing.md),
        TextField(
          key: const Key('mock-comment-field'),
          controller: _text,
          autofocus: true,
          minLines: 1,
          maxLines: 5,
          maxLength: mockMaxCommentChars,
          style: theme.textTheme.bodyLarge,
          decoration: InputDecoration(hintText: l10n.mock_comment_hint),
          onChanged: (_) => setState(() {}),
        ),
        CheckboxListTile(
          key: const Key('mock-send-now'),
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _sendNow,
          title: Text(l10n.mock_send_now),
          onChanged: (v) => setState(() => _sendNow = v ?? false),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              key: const Key('mock-comment-cancel'),
              onPressed: widget.onCancel,
              child: Text(l10n.cancel),
            ),
            const SizedBox(width: HermesSpacing.sm),
            FilledButton(
              key: const Key('mock-comment-confirm'),
              onPressed: _valid
                  ? () => widget.onConfirm(_text.text, _sendNow)
                  : null,
              child: Text(
                _sendNow ? l10n.mock_comment_send : l10n.mock_comment_add,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Wraps sheet content in the sheet's padding, above the keyboard.
/// Deviation (design.md conformance): M3 gives no sheet content padding;
/// 24dp sides is the M3 dialog's content padding.
Widget mockSheetBody(BuildContext context, Widget child) => Padding(
  padding: EdgeInsets.fromLTRB(
    HermesSpacing.xl,
    HermesSpacing.sm,
    HermesSpacing.xl,
    HermesSpacing.lg + MediaQuery.viewInsetsOf(context).bottom,
  ),
  child: child,
);

/// The bar at the foot of the Studio while comments exist (design MS7):
/// "3 comments" (or "2 done · 1 open" after a revision), Review and Send.
/// Deviation (design.md conformance): no M3 component fits; a custom bar
/// from roles and the type scale.
class MockCommentTray extends StatelessWidget {
  const MockCommentTray({
    required this.comments,
    required this.canSend,
    required this.onReview,
    required this.onSend,
    this.sending = false,
    super.key,
  });

  final MockComments comments;

  /// The gateway takes comments on a mock (`ui.mock`).
  final bool canSend;
  final bool sending;
  final VoidCallback onReview;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final drafts = comments.drafts.length;
    final overLimit = drafts > mockMaxCommentsPerSend;
    final note = overLimit
        ? l10n.mock_send_limit
        : drafts > 0 && !canSend
        ? l10n.mock_send_unavailable
        : null;
    return Material(
      key: const Key('mock-comment-tray'),
      color: theme.colorScheme.surfaceContainerHigh,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: HermesSpacing.lg,
            vertical: HermesSpacing.xs,
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: HermesSpacing.sm,
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      drafts > 0
                          ? l10n.mock_tray_count(drafts)
                          : l10n.mock_tray_status(
                              comments.done.length,
                              comments.open.length,
                            ),
                      key: const Key('mock-tray-count'),
                      style: theme.textTheme.labelLarge,
                    ),
                  ),
                  if (note != null)
                    Text(
                      note,
                      key: const Key('mock-tray-note'),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    key: const Key('mock-tray-review'),
                    onPressed: onReview,
                    child: Text(l10n.mock_review),
                  ),
                  if (drafts > 0) ...[
                    const SizedBox(width: HermesSpacing.sm),
                    FilledButton(
                      key: const Key('mock-tray-send'),
                      onPressed: overLimit || !canSend || sending
                          ? null
                          : onSend,
                      child: Text(l10n.mock_comment_send),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// What the owner did in the Review sheet.
abstract class MockReviewActions {
  void edit(MockComment draft);
  void delete(MockComment draft);
  void openDone(MockSentComment comment);
  void commentOnPart();
}

/// Review rows use `bodyMedium` titles, not the M3 list headline's
/// `bodyLarge` (deviation, design.md conformance), to keep a batch short.
///
/// The Review sheet's side margin for its rows: the sheet's 24dp, as its
/// headings, note field and switch rows use, so every row lines up.
const _reviewRowPadding = EdgeInsets.symmetric(horizontal: HermesSpacing.xl);

/// The Review sheet (design MS7): unsent comments to edit or delete, the
/// batch note, open and done comments, "Show done pins" and "Comment on a
/// part…", the TalkBack path to comment without pointing.
class MockReviewSheet extends StatelessWidget {
  const MockReviewSheet({
    required this.comments,
    required this.note,
    required this.actions,
    super.key,
  });

  final MockComments comments;
  final TextEditingController note;
  final MockReviewActions actions;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    Widget heading(String text) => Padding(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.xl,
        HermesSpacing.md,
        HermesSpacing.xl,
        HermesSpacing.xs,
      ),
      child: Semantics(
        header: true,
        child: Text(
          text,
          style: theme.textTheme.titleSmall?.copyWith(
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
    String label(String mid, String label) => label.isEmpty ? mid : label;
    return ListenableBuilder(
      listenable: comments,
      builder: (context, _) {
        final drafts = comments.drafts;
        final open = comments.open;
        final done = comments.done;
        return ListView(
          key: const Key('mock-review-sheet'),
          shrinkWrap: true,
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(context).bottom + HermesSpacing.lg,
          ),
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: HermesSpacing.xl),
              child: Text(
                l10n.mock_review_title,
                style: theme.textTheme.titleLarge,
              ),
            ),
            if (drafts.isNotEmpty) ...[
              heading(l10n.mock_review_unsent),
              for (final d in drafts)
                ListTile(
                  key: Key('mock-review-draft-${d.id}'),
                  contentPadding: _reviewRowPadding,
                  title: Text(
                    l10n.mock_pin_label(
                      comments.draftNumber(d),
                      label(d.mid, d.label),
                    ),
                    style: theme.textTheme.bodyMedium,
                  ),
                  subtitle: Text(
                    [
                      if (d.partRemoved) l10n.mock_part_removed,
                      if (d.reopens != null) l10n.mock_reopens(d.reopens!),
                      d.text,
                    ].join(' · '),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        tooltip: l10n.mock_edit_comment,
                        icon: const Icon(HermesIcons.edit),
                        onPressed: () => actions.edit(d),
                      ),
                      IconButton(
                        key: Key('mock-review-delete-${d.id}'),
                        tooltip: l10n.mock_delete_comment,
                        icon: const Icon(HermesIcons.delete),
                        onPressed: () => actions.delete(d),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: HermesSpacing.xl,
                ),
                child: TextField(
                  key: const Key('mock-review-note'),
                  controller: note,
                  minLines: 1,
                  maxLines: 3,
                  maxLength: mockMaxCommentChars,
                  decoration: InputDecoration(labelText: l10n.mock_review_note),
                ),
              ),
            ],
            if (open.isNotEmpty) ...[
              heading(l10n.mock_review_open),
              for (final c in open)
                ListTile(
                  key: Key('mock-review-open-${c.n}'),
                  contentPadding: _reviewRowPadding,
                  title: Text(
                    l10n.mock_pin_label(c.n, label(c.mid, c.label)),
                    style: theme.textTheme.bodyMedium,
                  ),
                  subtitle: c.text.isEmpty ? null : Text(c.text),
                ),
            ],
            if (done.isNotEmpty) ...[
              heading(l10n.mock_review_done),
              for (final c in done)
                ListTile(
                  key: Key('mock-review-done-${c.n}'),
                  contentPadding: _reviewRowPadding,
                  leading: const Icon(HermesIcons.checkCircle),
                  title: Text(
                    l10n.mock_pin_label(c.n, label(c.mid, c.label)),
                    style: theme.textTheme.bodyMedium,
                  ),
                  subtitle: c.reply == null ? null : Text(c.reply!),
                  onTap: () => actions.openDone(c),
                ),
              SwitchListTile(
                key: const Key('mock-show-done-pins'),
                contentPadding: _reviewRowPadding,
                title: Text(l10n.mock_show_done_pins),
                value: comments.showDone,
                onChanged: (v) => comments.showDone = v,
              ),
            ],
            const Divider(),
            ListTile(
              key: const Key('mock-comment-on-part'),
              contentPadding: _reviewRowPadding,
              leading: const Icon(HermesIcons.listAlt),
              title: Text(l10n.mock_comment_on_part),
              onTap: actions.commentOnPart,
            ),
          ],
        );
      },
    );
  }
}

/// A done comment (design MS7): the owner's comment, the agent's reply as
/// plain text, Reopen, and a new comment on the same part.
class MockDoneDetail extends StatelessWidget {
  const MockDoneDetail({
    required this.comment,
    required this.onReopen,
    required this.onNewComment,
    super.key,
  });

  final MockSentComment comment;
  final VoidCallback onReopen;
  final VoidCallback onNewComment;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Column(
      key: const Key('mock-done-detail'),
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.mock_pin_label(
            comment.n,
            comment.label.isEmpty ? comment.mid : comment.label,
          ),
          style: theme.textTheme.titleMedium,
        ),
        if (comment.text.isNotEmpty) ...[
          const SizedBox(height: HermesSpacing.md),
          Text(l10n.mock_done_your_comment, style: theme.textTheme.labelLarge),
          Text(comment.text, style: theme.textTheme.bodyMedium),
        ],
        if (comment.reply != null) ...[
          const SizedBox(height: HermesSpacing.md),
          Text(l10n.mock_done_reply, style: theme.textTheme.labelLarge),
          // Model text: shown as plain text, it grants nothing.
          Text(comment.reply!, style: theme.textTheme.bodyMedium),
        ],
        const SizedBox(height: HermesSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: onNewComment,
              child: Text(l10n.mock_new_comment),
            ),
            TextButton(
              key: const Key('mock-done-reopen'),
              onPressed: onReopen,
              child: Text(l10n.mock_reopen),
            ),
          ],
        ),
      ],
    );
  }
}

/// The mock's labelled parts, to comment on one without pointing.
class MockPartsList extends StatelessWidget {
  const MockPartsList({required this.parts, required this.onPick, super.key});

  final List<MockPart> parts;
  final ValueChanged<MockPart> onPick;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return ListView(
      key: const Key('mock-parts-list'),
      shrinkWrap: true,
      children: [
        Padding(
          padding: EdgeInsets.zero,
          child: Text(l10n.mock_parts_title, style: theme.textTheme.titleLarge),
        ),
        if (parts.isEmpty)
          Padding(
            padding: const EdgeInsets.all(HermesSpacing.xl),
            child: Text(l10n.mock_parts_empty),
          ),
        for (final part in parts)
          ListTile(
            key: Key('mock-part-${part.mid}'),
            contentPadding: EdgeInsets.zero,
            title: Text(part.label.isEmpty ? part.mid : part.label),
            onTap: () => onPick(part),
          ),
      ],
    );
  }
}

/// The inspector (design MS3b): the failing rules of the latest refused
/// attempt, each with "Waive for this mock", and the rules the owner
/// waived, each with its reason and a remove action.
class MockInspector extends StatelessWidget {
  const MockInspector({
    required this.findings,
    required this.waivers,
    this.onWaive,
    this.onUnwaive,
    super.key,
  });

  final List<MockFinding> findings;
  final List<MockWaiver> waivers;
  final ValueChanged<MockFinding>? onWaive;
  final ValueChanged<MockWaiver>? onUnwaive;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return ListView(
      key: const Key('mock-inspector'),
      shrinkWrap: true,
      children: [
        Padding(
          padding: EdgeInsets.zero,
          child: Text(
            l10n.mock_inspector_title,
            style: theme.textTheme.titleLarge,
          ),
        ),
        if (findings.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.only(top: HermesSpacing.md),
            child: Text(
              l10n.mock_findings_title,
              style: theme.textTheme.titleSmall?.copyWith(color: scheme.error),
            ),
          ),
          for (final f in findings)
            ListTile(
              key: Key('mock-finding-${f.rule}'),
              contentPadding: EdgeInsets.zero,
              leading: Icon(HermesIcons.error, color: scheme.error),
              title: Text(f.rule),
              subtitle: Text(
                [f.text, if (f.mids.isNotEmpty) f.mids.join(', ')].join('\n'),
                style: theme.textTheme.bodyMedium,
              ),
              isThreeLine: f.mids.isNotEmpty,
              trailing: onWaive == null
                  ? null
                  : TextButton(
                      key: Key('mock-waive-${f.rule}'),
                      onPressed: () => onWaive!(f),
                      child: Text(l10n.mock_waive),
                    ),
            ),
        ],
        Padding(
          // The sheet body already sets the side margins.
          padding: const EdgeInsets.only(top: HermesSpacing.md),
          child: Text(
            l10n.mock_waivers_title,
            style: theme.textTheme.titleSmall,
          ),
        ),
        if (waivers.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: HermesSpacing.md),
            child: Text(l10n.mock_no_waivers),
          ),
        for (final w in waivers)
          ListTile(
            key: Key('mock-waiver-${w.rule}'),
            contentPadding: EdgeInsets.zero,
            title: Text(w.rule),
            subtitle: Text(w.reason, style: theme.textTheme.bodyMedium),
            trailing: onUnwaive == null
                ? null
                : IconButton(
                    key: Key('mock-unwaive-${w.rule}'),
                    tooltip: l10n.mock_waiver_remove,
                    icon: const Icon(HermesIcons.removeCircle),
                    onPressed: () => onUnwaive!(w),
                  ),
          ),
        const SizedBox(height: HermesSpacing.lg),
      ],
    );
  }
}

/// Asks the owner why [rule] does not apply to this mock (1 to 200
/// characters, required). Returns the reason, or `null` when cancelled.
Future<String?> showMockWaiveDialog(BuildContext context, String rule) =>
    showDialog<String>(
      context: context,
      builder: (context) => _WaiveDialog(rule: rule),
    );

class _WaiveDialog extends StatefulWidget {
  const _WaiveDialog({required this.rule});
  final String rule;

  @override
  State<_WaiveDialog> createState() => _WaiveDialogState();
}

class _WaiveDialogState extends State<_WaiveDialog> {
  final _reason = TextEditingController();

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  bool get _valid {
    final reason = _reason.text.trim();
    return reason.isNotEmpty && reason.length <= mockMaxWaiverReasonChars;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: const Key('mock-waive-dialog'),
      title: Text(l10n.mock_waive_title(widget.rule)),
      content: TextField(
        key: const Key('mock-waive-reason'),
        controller: _reason,
        autofocus: true,
        maxLength: mockMaxWaiverReasonChars,
        decoration: InputDecoration(
          labelText: l10n.mock_waive_reason,
          hintText: l10n.mock_waive_reason_hint,
        ),
        onChanged: (_) => setState(() {}),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('mock-waive-confirm'),
          onPressed: _valid
              ? () => Navigator.of(context).pop(_reason.text.trim())
              : null,
          child: Text(l10n.mock_waive_confirm),
        ),
      ],
    );
  }
}
