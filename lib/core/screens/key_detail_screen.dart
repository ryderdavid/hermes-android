import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/key_slot.dart';
import '../services/app_notices.dart';
import '../services/keys_client.dart';
import '../theme/hermes_theme.dart';
import '../widgets/activity_pane.dart' show formatActivityAge;
import 'keys_settings_screen.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One slot (openspec keys-settings 3.2, artboard 2): its status, the last
/// four characters, when and from where it was added, where it is stored,
/// and Replace key, Test now and Remove key. The key itself is never shown.
class KeyDetailScreen extends StatefulWidget {
  const KeyDetailScreen({
    required this.source,
    required this.slot,
    this.onReplace = keyActionNotYet,
    this.onSignIn = keyActionNotYet,
    this.now,
    super.key,
  });

  final KeysSource source;

  /// The slot as listed; refreshed from `keys.get` for the detail fields.
  final KeySlot slot;
  final KeySlotAction onReplace;
  final KeySlotAction onSignIn;
  final DateTime Function()? now;

  static const testKey = Key('key-detail-test');
  static const removeKey = Key('key-detail-remove');
  static const removeConfirmKey = Key('key-detail-remove-confirm');

  @override
  State<KeyDetailScreen> createState() => _KeyDetailScreenState();
}

class _KeyDetailScreenState extends State<KeyDetailScreen> {
  late KeySlot _slot = widget.slot;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    unawaited(_refresh());
  }

  Future<void> _refresh() async {
    try {
      final slot = await widget.source.get(_slot.id);
      if (mounted) setState(() => _slot = slot);
    } catch (_) {
      // The listed slot is still shown; only the detail lines are missing.
    }
  }

  Future<void> _test() async {
    setState(() => _busy = true);
    try {
      final slot = await widget.source.test(_slot.id);
      if (mounted) setState(() => _slot = slot);
    } catch (_) {
      _failed();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Dialog only, no biometric (Resolved Q2): the vault item is kept.
  Future<void> _remove() async {
    final l10n = context.l10n;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(HermesIcons.delete),
        title: Text(l10n.keys_remove_title(_slot.name)),
        content: Text(
          l10n.keys_remove_body(_slot.owner.isEmpty ? _slot.name : _slot.owner),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: KeyDetailScreen.removeConfirmKey,
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.keys_remove_confirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _busy = true);
    try {
      await widget.source.remove(_slot.id);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      _failed();
      if (mounted) setState(() => _busy = false);
    }
  }

  void _failed() {
    if (!mounted) return;
    appNotices.error(context.l10n.keys_action_failed);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final slot = _slot;
    final isKey = slot.kind == KeyKind.key;
    final hasValue =
        slot.status != KeyStatus.missing &&
        slot.status != KeyStatus.needsSignIn;
    final ownerLabel = switch (slot.ownerKind) {
      KeyOwnerKind.mcp => l10n.keys_owner_mcp,
      KeyOwnerKind.plugin => l10n.keys_owner_plugin,
      KeyOwnerKind.provider => l10n.keys_owner_provider,
    };
    return Scaffold(
      appBar: AppBar(),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.lg,
          0,
          HermesSpacing.lg,
          HermesSpacing.xl,
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.xl),
            child: Row(
              children: [
                TonalIcon(keySlotIcon(slot), size: 56),
                const SizedBox(width: HermesSpacing.lg),
                Expanded(
                  child: LargeHeader(
                    title: slot.name,
                    subtitle: slot.toolCount == null
                        ? ownerLabel
                        : '$ownerLabel · ${l10n.keys_tool_count(slot.toolCount!)}',
                    padding: EdgeInsets.zero,
                  ),
                ),
              ],
            ),
          ),
          _StatusPanel(slot: slot, now: widget.now?.call() ?? DateTime.now()),
          const SizedBox(height: HermesSpacing.xl),
          if (isKey && hasValue) ...[
            SegmentedListGroup(
              title: l10n.keys_section_key,
              padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
              children: _keyRows(context, slot),
            ),
          ],
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: _busy
                      ? null
                      : () => isKey
                            ? widget.onReplace(context, slot)
                            : widget.onSignIn(context, slot),
                  child: Text(
                    !isKey
                        ? l10n.keys_sign_in
                        : hasValue
                        ? l10n.keys_replace
                        : l10n.keys_add_key,
                  ),
                ),
              ),
              if (hasValue) ...[
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: FilledButton.tonal(
                    key: KeyDetailScreen.testKey,
                    onPressed: _busy ? null : _test,
                    child: Text(_busy ? l10n.keys_testing : l10n.keys_test_now),
                  ),
                ),
              ],
            ],
          ),
          if (isKey && slot.source == KeySource.onePassword) ...[
            const SizedBox(height: HermesSpacing.lg),
            Align(
              alignment: AlignmentDirectional.centerStart,
              child: TextButton(
                key: KeyDetailScreen.removeKey,
                style: TextButton.styleFrom(foregroundColor: scheme.error),
                onPressed: _busy ? null : _remove,
                child: Text(l10n.keys_remove),
              ),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _keyRows(BuildContext context, KeySlot slot) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toLanguageTag();
    return [
      SegmentedTile(
        minHeight: 56,
        title: slot.last4 == null
            ? l10n.keys_masked_unknown
            : '•••• •••• •••• ${slot.last4}',
        subtitle: l10n.keys_hidden_for_good,
      ),
      if (slot.addedAt != null)
        SegmentedTile(
          minHeight: 56,
          title: l10n.keys_added_on(
            DateFormat.yMMMd(locale).format(slot.addedAt!),
          ),
          subtitle: slot.addedFrom == null
              ? null
              : l10n.keys_added_from(slot.addedFrom!),
        ),
      if (slot.source == KeySource.dotenv)
        SegmentedTile(
          minHeight: 56,
          title: l10n.keys_set_in_dotenv,
          subtitle: l10n.keys_dotenv_detail,
          subtitleMaxLines: 2,
        )
      else
        SegmentedTile(
          minHeight: 56,
          title: slot.itemTitle == null
              ? l10n.keys_in_1password
              : l10n.keys_item_named(slot.itemTitle!),
          subtitle: slot.vault == null ? null : l10n.keys_vault(slot.vault!),
        ),
    ];
  }
}

/// The status block at the top of the page, on a container role matching
/// the status; the status is always in words.
class _StatusPanel extends StatelessWidget {
  const _StatusPanel({required this.slot, required this.now});

  final KeySlot slot;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final muted = (scheme.surfaceContainerHighest, scheme.onSurfaceVariant);
    final positive = (scheme.primaryContainer, scheme.onPrimaryContainer);
    final (title, icon, (fill, ink)) = switch (slot.status) {
      KeyStatus.working => (
        slot.kind == KeyKind.signIn ? l10n.keys_signed_in : l10n.keys_working,
        HermesIcons.check,
        positive,
      ),
      KeyStatus.setUntested => (
        l10n.keys_set_untested,
        HermesIcons.check,
        positive,
      ),
      KeyStatus.failing => (
        keyRejectedLabel(context, slot),
        HermesIcons.warning,
        (scheme.errorContainer, scheme.onErrorContainer),
      ),
      KeyStatus.missing => (l10n.keys_no_key, HermesIcons.key, muted),
      KeyStatus.needsSignIn => (
        l10n.keys_needs_sign_in,
        HermesIcons.login,
        muted,
      ),
      KeyStatus.unknown => (l10n.keys_status_unknown, HermesIcons.info, muted),
    };
    final lines = [
      if (slot.lastUsed != null)
        l10n.keys_last_used(formatActivityAge(l10n, slot.lastUsed!, now)),
      if (slot.lastChecked != null)
        l10n.keys_last_checked_at(
          MaterialLocalizations.of(context).formatTimeOfDay(
            TimeOfDay.fromDateTime(slot.lastChecked!),
            alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
          ),
        ),
    ];
    return Material(
      color: fill,
      borderRadius: BorderRadius.circular(HermesRadius.xl),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: HermesSpacing.lg,
          vertical: HermesSpacing.lg,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: ink),
            const SizedBox(width: HermesSpacing.md),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: theme.textTheme.titleMedium?.copyWith(color: ink),
                  ),
                  if (lines.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      lines.join(' '),
                      style: theme.textTheme.bodyMedium?.copyWith(color: ink),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
