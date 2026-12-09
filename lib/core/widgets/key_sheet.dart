import 'dart:async';
import 'dart:convert';

import 'package:crypto/crypto.dart';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/key_slot.dart';
import '../services/key_confirmation.dart';
import '../services/key_restore_window.dart';
import '../services/keys_client.dart';
import '../theme/hermes_theme.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Opens the add/replace sheet (openspec keys-settings 3.3, artboard 3) and
/// resolves with the slot as the gateway last reported it, or null when
/// nothing was written.
Future<KeySlot?> showKeySheet(
  BuildContext context, {
  required KeysSource source,
  required KeySlot slot,
  KeyConfirmer? confirmer,
  KeyRestoreWindows? restoreWindows,
}) {
  return showModalBottomSheet<KeySlot>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => KeySheet(
      source: source,
      slot: slot,
      confirmer: confirmer,
      restoreWindows: restoreWindows,
    ),
  );
}

/// The steps of the sheet, in the mock's order; [rejected] and [restored]
/// follow a failed test.
enum KeySheetStep { entry, confirm, saving, saved, rejected, restored }

/// Paste a key, confirm with a strong biometric, save, see the result.
///
/// The key lives only in the field's controller and in the one `keys.set`
/// request; the field is cleared as soon as that request returns, whatever
/// it answered. It is never logged or shown (obscured, no reveal toggle).
/// A pasted key is cleared from the clipboard once saved or when the sheet
/// closes, if the clipboard still holds it (D5).
class KeySheet extends StatefulWidget {
  const KeySheet({
    required this.source,
    required this.slot,
    this.confirmer,
    this.restoreWindow = const Duration(minutes: 10),
    this.restoreWindows,
    super.key,
  });

  final KeysSource source;
  final KeySlot slot;

  /// Defaults to [platformKeyConfirmer].
  final KeyConfirmer? confirmer;

  /// How long "Restore previous key" is offered after a failed test
  /// (design Risks; the gateway allows 10 minutes).
  final Duration restoreWindow;

  /// Where a failed replace is recorded so the detail page can offer the
  /// restore after this sheet closes; defaults to [keyRestoreWindows].
  final KeyRestoreWindows? restoreWindows;

  static const fieldKey = Key('key-sheet-field');
  static const pasteKey = Key('key-sheet-paste');
  static const saveKey = Key('key-sheet-save');
  static const doneKey = Key('key-sheet-done');
  static const restoreKey = Key('key-sheet-restore');
  static const retryKey = Key('key-sheet-retry');

  @override
  State<KeySheet> createState() => _KeySheetState();
}

class _KeySheetState extends State<KeySheet> {
  final _field = TextEditingController();
  KeySheetStep _step = KeySheetStep.entry;
  late KeySlot _slot = widget.slot;

  /// Whether the slot had a value before this sheet wrote one: only then is
  /// there an old key to revoke or restore.
  late final bool _replacing =
      widget.slot.status != KeyStatus.missing &&
      widget.slot.status != KeyStatus.needsSignIn;
  KeyWriteOutcome? _outcome;
  String? _error;
  bool _restoreOffered = false;
  Timer? _restoreTimer;

  /// A digest of the text last pasted from the clipboard, so the clipboard
  /// can be cleared only while it still holds that key; the key itself is
  /// not kept.
  Digest? _pastedDigest;

  KeyRestoreWindows get _windows => widget.restoreWindows ?? keyRestoreWindows;

  KeyConfirmer get _confirmer => widget.confirmer ?? platformKeyConfirmer();

  String get _owner => _slot.owner.isEmpty ? _slot.name : _slot.owner;

  String get _last4 => _slot.last4 ?? '••••';

  @override
  void initState() {
    super.initState();
    _field.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _restoreTimer?.cancel();
    _field.dispose();
    unawaited(_clearPastedClipboard());
    super.dispose();
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text?.trim();
    if (text == null || text.isEmpty || !mounted) return;
    _pastedDigest = sha256.convert(utf8.encode(text));
    _field.text = text;
  }

  /// Empties the clipboard if it still holds the pasted key (D5).
  Future<void> _clearPastedClipboard() async {
    final pasted = _pastedDigest;
    if (pasted == null) return;
    _pastedDigest = null;
    try {
      final text = (await Clipboard.getData(Clipboard.kTextPlain))?.text;
      if (text == null || sha256.convert(utf8.encode(text.trim())) != pasted) {
        return;
      }
      await Clipboard.setData(const ClipboardData(text: ''));
    } catch (_) {
      // No clipboard access: nothing to clear.
    }
  }

  /// Biometric, then a nonce. Null when the owner cancelled or the device
  /// cannot confirm; [_error] says why where there is something to say.
  Future<String?> _confirmAndChallenge() async {
    final l10n = context.l10n;
    setState(() {
      _step = KeySheetStep.confirm;
      _error = null;
    });
    final confirmation = await _confirmer.confirm(
      reason: l10n.keys_confirm_reason,
    );
    if (!mounted) return null;
    if (confirmation != KeyConfirmation.confirmed) {
      if (confirmation == KeyConfirmation.unavailable) {
        _error = l10n.keys_confirm_unavailable;
      }
      return null;
    }
    return widget.source.challenge(_slot.id);
  }

  Future<void> _save() async {
    if (_field.text.trim().isEmpty) return;
    String? nonce;
    try {
      nonce = await _confirmAndChallenge();
    } catch (e) {
      _fail(e, back: KeySheetStep.entry);
      return;
    }
    if (!mounted) return;
    if (nonce == null) {
      setState(() => _step = KeySheetStep.entry);
      return;
    }
    setState(() => _step = KeySheetStep.saving);
    try {
      final result = await widget.source.set(
        _slot.id,
        _field.text.trim(),
        nonce,
      );
      unawaited(_clearPastedClipboard());
      if (result.outcome == KeyWriteOutcome.failing && _replacing) {
        _windows.open(_slot.id);
      } else {
        _windows.close(_slot.id);
      }
      if (!mounted) return;
      _field.clear();
      setState(() {
        _slot = result.slot ?? _slot;
        _outcome = result.outcome;
        if (result.outcome == KeyWriteOutcome.failing) {
          _step = KeySheetStep.rejected;
          _offerRestore();
        } else {
          _step = KeySheetStep.saved;
        }
      });
    } catch (e) {
      if (!mounted) return;
      _field.clear();
      _fail(e, back: KeySheetStep.entry);
    }
  }

  void _offerRestore() {
    if (!_replacing) return;
    _restoreOffered = true;
    _restoreTimer?.cancel();
    _restoreTimer = Timer(widget.restoreWindow, () {
      if (mounted) setState(() => _restoreOffered = false);
    });
  }

  Future<void> _restore() async {
    String? nonce;
    try {
      nonce = await _confirmAndChallenge();
    } catch (e) {
      _fail(e, back: KeySheetStep.rejected);
      return;
    }
    if (!mounted) return;
    if (nonce == null) {
      setState(() => _step = KeySheetStep.rejected);
      return;
    }
    setState(() => _step = KeySheetStep.saving);
    try {
      final result = await widget.source.restorePrevious(_slot.id, nonce);
      _windows.close(_slot.id);
      if (!mounted) return;
      _restoreTimer?.cancel();
      setState(() {
        _slot = result.slot ?? _slot;
        _outcome = result.outcome;
        _restoreOffered = false;
        _step = KeySheetStep.restored;
      });
    } catch (e) {
      if (e is KeysError && e.reason == 'nothing_to_restore') {
        _restoreOffered = false;
        _windows.close(_slot.id);
      }
      _fail(e, back: KeySheetStep.rejected);
    }
  }

  void _fail(Object error, {required KeySheetStep back}) {
    if (!mounted) return;
    final l10n = context.l10n;
    setState(() {
      _step = back;
      _error = switch (error) {
        KeysUnsupported() => l10n.keys_error_unsupported,
        KeysError(reason: 'nonce_invalid' || 'nonce_expired') =>
          l10n.keys_error_nonce,
        KeysError(reason: 'write_failed') => l10n.keys_error_write_failed,
        KeysError(reason: 'not_hermes_item') => l10n.keys_error_not_hermes,
        KeysError(reason: 'nothing_to_restore') =>
          l10n.keys_error_nothing_to_restore,
        _ => l10n.keys_action_failed,
      };
    });
  }

  void _close() => Navigator.of(
    context,
  ).pop(_step == KeySheetStep.entry && _outcome == null ? null : _slot);

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _step != KeySheetStep.confirm && _step != KeySheetStep.saving,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          HermesSpacing.xl,
          0,
          HermesSpacing.xl,
          HermesSpacing.xxl + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: AnimatedSize(
          duration: const Duration(milliseconds: 200),
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: double.infinity,
            child: switch (_step) {
              KeySheetStep.entry => _entry(context),
              KeySheetStep.confirm => _confirmView(context),
              KeySheetStep.saving => _savingView(context),
              KeySheetStep.saved ||
              KeySheetStep.restored => _savedView(context),
              KeySheetStep.rejected => _rejectedView(context),
            },
          ),
        ),
      ),
    );
  }

  Widget _entry(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final value = _field.text.trim();
    final helper = value.isEmpty
        ? l10n.keys_sheet_nothing_pasted
        : l10n.keys_sheet_pasted_ends_in(
            value.substring(value.length < 4 ? 0 : value.length - 4),
          );
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          _replacing
              ? l10n.keys_sheet_replace_title(_slot.name)
              : l10n.keys_sheet_add_title(_slot.name),
          style: theme.textTheme.headlineSmall,
        ),
        const SizedBox(height: HermesSpacing.sm),
        Text(
          l10n.keys_sheet_body(_owner),
          style: theme.textTheme.bodyMedium?.copyWith(
            color: scheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: HermesSpacing.xl),
        TextField(
          key: KeySheet.fieldKey,
          controller: _field,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          enableIMEPersonalizedLearning: false,
          keyboardType: TextInputType.visiblePassword,
          decoration: InputDecoration(
            labelText: l10n.keys_sheet_field_label,
            hintText: l10n.keys_sheet_field_hint,
            helperText: _error == null ? helper : null,
            errorText: _error,
            errorMaxLines: 3,
            suffixIcon: Padding(
              padding: const EdgeInsetsDirectional.only(end: HermesSpacing.sm),
              child: FilledButton.tonal(
                key: KeySheet.pasteKey,
                onPressed: _paste,
                child: Text(l10n.keys_sheet_paste),
              ),
            ),
          ),
        ),
        const SizedBox(height: HermesSpacing.xl),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(onPressed: _close, child: Text(l10n.cancel)),
            const SizedBox(width: HermesSpacing.sm),
            FilledButton(
              key: KeySheet.saveKey,
              onPressed: value.isEmpty ? null : _save,
              child: Text(l10n.save),
            ),
          ],
        ),
      ],
    );
  }

  Widget _confirmView(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final muted = theme.textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: HermesSpacing.sm),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            l10n.keys_confirm_title,
            style: theme.textTheme.headlineSmall,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HermesSpacing.lg),
          Text(
            l10n.keys_confirm_body,
            style: muted,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: HermesSpacing.lg),
          const TonalIcon(HermesIcons.fingerprint, size: 72),
          const SizedBox(height: HermesSpacing.lg),
          Text(l10n.keys_confirm_touch, style: muted),
        ],
      ),
    );
  }

  Widget _savingView(BuildContext context) {
    final l10n = context.l10n;
    final restoring = _outcome == KeyWriteOutcome.failing;
    final label = restoring
        ? l10n.keys_sheet_restoring
        : l10n.keys_sheet_saving(_owner);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: HermesSpacing.xl),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExpressiveLoadingIndicator(semanticsLabel: label),
          const SizedBox(height: HermesSpacing.lg),
          Semantics(
            liveRegion: true,
            child: Text(
              label,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _savedView(BuildContext context) {
    final l10n = context.l10n;
    final restored = _step == KeySheetStep.restored;
    final String body;
    if (restored) {
      body = l10n.keys_sheet_restored_body(_last4);
    } else if (_outcome == KeyWriteOutcome.working) {
      body = _replacing
          ? '${l10n.keys_sheet_accepted(_owner, _last4)} '
                '${l10n.keys_sheet_revoke_old(_owner)}'
          : l10n.keys_sheet_accepted(_owner, _last4);
    } else {
      body = _replacing
          ? '${l10n.keys_sheet_untested(_owner, _last4)} '
                '${l10n.keys_sheet_revoke_old(_owner)}'
          : l10n.keys_sheet_untested(_owner, _last4);
    }
    return _ResultView(
      icon: HermesIcons.check,
      title: restored ? l10n.keys_sheet_restored : l10n.keys_sheet_saved,
      body: body,
      actions: [
        FilledButton(
          key: KeySheet.doneKey,
          onPressed: _close,
          child: Text(l10n.keys_done),
        ),
      ],
    );
  }

  Widget _rejectedView(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final canRestore = _restoreOffered;
    return _ResultView(
      icon: HermesIcons.warning,
      tone: (scheme.errorContainer, scheme.onErrorContainer),
      title: l10n.keys_sheet_rejected_title(_owner),
      body: canRestore
          ? l10n.keys_sheet_rejected_restore(_last4)
          : l10n.keys_sheet_rejected_body(_last4),
      error: _error,
      actions: [
        TextButton(
          key: KeySheet.retryKey,
          onPressed: () => setState(() {
            _error = null;
            _step = KeySheetStep.entry;
          }),
          child: Text(l10n.keys_sheet_try_another),
        ),
        if (canRestore)
          FilledButton(
            key: KeySheet.restoreKey,
            onPressed: _restore,
            child: Text(l10n.keys_sheet_restore),
          )
        else
          FilledButton(
            key: KeySheet.doneKey,
            onPressed: _close,
            child: Text(l10n.keys_done),
          ),
      ],
    );
  }
}

/// A result: tonal icon, title, one paragraph, actions at the end.
class _ResultView extends StatelessWidget {
  const _ResultView({
    required this.icon,
    required this.title,
    required this.body,
    required this.actions,
    this.tone,
    this.error,
  });

  final IconData icon;
  final (Color, Color)? tone;
  final String title;
  final String body;
  final String? error;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TonalIcon(icon, tone: tone),
            const SizedBox(width: HermesSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    liveRegion: true,
                    child: Text(title, style: theme.textTheme.headlineSmall),
                  ),
                  const SizedBox(height: HermesSpacing.xs),
                  Text(
                    body,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (error != null) ...[
                    const SizedBox(height: HermesSpacing.sm),
                    Text(
                      error!,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.error,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: HermesSpacing.xl),
        Wrap(
          alignment: WrapAlignment.end,
          spacing: HermesSpacing.sm,
          runSpacing: HermesSpacing.sm,
          children: actions,
        ),
      ],
    );
  }
}
