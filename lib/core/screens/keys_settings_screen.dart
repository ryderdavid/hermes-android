import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/connection.dart';
import '../models/key_slot.dart';
import '../services/app_notices.dart';
import '../services/desktop_gateway_client.dart';
import '../services/key_confirmation.dart';
import '../services/key_restore_window.dart';
import '../services/keys_client.dart';
import '../theme/hermes_theme.dart';
import '../widgets/activity_pane.dart' show formatActivityAge;
import '../widgets/hermes_components.dart';
import '../widgets/key_sheet.dart';
import '../widgets/settings_group.dart';
import 'key_detail_screen.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// An action on a slot: add or replace its key, or sign in. The pages
/// reload the slot after it returns.
typedef KeySlotAction =
    Future<void> Function(BuildContext context, KeySlot slot);

/// Opens the add/replace sheet (keys-settings 3.3) for [slot].
Future<void> replaceKeySlot(
  BuildContext context,
  KeysSource source,
  KeySlot slot, {
  KeyConfirmer? confirmer,
  KeyRestoreWindows? restoreWindows,
}) => showKeySheet(
  context,
  source: source,
  slot: slot,
  confirmer: confirmer,
  restoreWindows: restoreWindows,
);

/// Starts [slot]'s OAuth sign-in (keys-settings 3.4) through `keys.sign_in`.
/// A gateway without the method gets a calm notice, not an error.
Future<void> signInKeySlot(
  BuildContext context,
  KeysSource source,
  KeySlot slot, {
  Future<bool> Function(Uri url)? openUrl,
}) async {
  final l10n = context.l10n;
  try {
    final result = await source.signIn(slot.id);
    final url = result.url;
    if (url != null) {
      final opened = await (openUrl ?? _openExternally)(url);
      if (!opened) {
        appNotices.error(l10n.keys_action_failed);
        return;
      }
      appNotices.info(l10n.keys_sign_in_in_browser);
    } else {
      appNotices.info(l10n.keys_sign_in_started);
    }
  } on KeysUnsupported {
    appNotices.info(l10n.keys_sign_in_unavailable);
  } catch (_) {
    appNotices.error(l10n.keys_action_failed);
  }
}

Future<bool> _openExternally(Uri url) =>
    launchUrl(url, mode: LaunchMode.externalApplication);

/// Settings › Keys (openspec keys-settings 3.1, artboard 1): every slot,
/// "Needs attention" first, then plugins and MCP servers, then model and
/// voice providers. Only the last four characters of a key are ever shown.
class KeysSettingsScreen extends StatefulWidget {
  const KeysSettingsScreen({
    required this.source,
    this.onReplace,
    this.onSignIn,
    this.confirmer,
    this.now,
    super.key,
  });

  final KeysSource source;

  /// Add or replace a key; defaults to [replaceKeySlot].
  final KeySlotAction? onReplace;

  /// Start an OAuth sign-in; defaults to [signInKeySlot].
  final KeySlotAction? onSignIn;

  /// The strong-biometric confirmation; tests pass a fake.
  final KeyConfirmer? confirmer;

  /// The clock for "9m ago"; tests pin it.
  final DateTime Function()? now;

  static Key rowKey(String id) => Key('keys-row-$id');

  @override
  State<KeysSettingsScreen> createState() => _KeysSettingsScreenState();
}

class _KeysSettingsScreenState extends State<KeysSettingsScreen> {
  KeyList? _list;
  bool _loading = true;
  bool _unsupported = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.source.list();
      if (!mounted) return;
      setState(() {
        _list = list;
        _loading = false;
      });
    } on KeysUnsupported {
      if (!mounted) return;
      setState(() {
        _unsupported = true;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _replace(KeySlot slot) async {
    await (widget.onReplace ??
        (context, slot) => replaceKeySlot(
          context,
          widget.source,
          slot,
          confirmer: widget.confirmer,
        ))(context, slot);
    if (mounted) unawaited(_load());
  }

  Future<void> _signIn(KeySlot slot) async {
    await (widget.onSignIn ??
        (context, slot) =>
            signInKeySlot(context, widget.source, slot))(context, slot);
    if (mounted) unawaited(_load());
  }

  Future<void> _open(KeySlot slot) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KeyDetailScreen(
          source: widget.source,
          slot: slot,
          onReplace: widget.onReplace,
          onSignIn: widget.onSignIn,
          confirmer: widget.confirmer,
          now: widget.now,
        ),
      ),
    );
    if (mounted) unawaited(_load());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final list = _list;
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
          LargeHeader(
            title: l10n.keys_title,
            padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.sm),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.xl),
            child: Text(
              l10n.keys_intro,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          if (_loading && list == null)
            const Center(child: ExpressiveLoadingIndicator())
          else if (_unsupported)
            ErrorState.unsupported(
              title: l10n.keys_title,
              message: l10n.keys_unsupported,
            )
          else if (list == null)
            ErrorState(
              title: l10n.keys_load_failed,
              message: _error ?? '',
              onRetry: _load,
            )
          else if (list.slots.isEmpty)
            EmptyState(
              icon: HermesIcons.key,
              title: l10n.keys_title,
              message: l10n.keys_empty,
            )
          else
            ..._groups(context, list),
        ],
      ),
    );
  }

  List<Widget> _groups(BuildContext context, KeyList list) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final attention = [
      for (final slot in list.slots)
        if (slot.needsAttention) slot,
    ];
    final rest = list.slots.where((s) => !s.needsAttention);
    final plugins = [
      for (final slot in rest)
        if (slot.ownerKind != KeyOwnerKind.provider) slot,
    ];
    final providers = [
      for (final slot in rest)
        if (slot.ownerKind == KeyOwnerKind.provider) slot,
    ];
    return [
      if (attention.isNotEmpty)
        SegmentedListGroup(
          title: l10n.keys_group_attention,
          padding: const EdgeInsets.only(bottom: HermesSpacing.xl),
          children: [for (final slot in attention) _attentionRow(slot)],
        ),
      if (plugins.isNotEmpty)
        SettingsGroup(
          title: l10n.keys_group_plugins,
          children: [for (final slot in plugins) _row(slot)],
        ),
      if (providers.isNotEmpty)
        SettingsGroup(
          title: l10n.keys_group_providers,
          children: [for (final slot in providers) _row(slot)],
        ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Row(
          children: [
            Icon(
              HermesIcons.lock,
              size: 16,
              color: theme.colorScheme.onSurfaceVariant,
            ),
            const SizedBox(width: HermesSpacing.sm),
            Expanded(
              child: Text(
                list.vault == null
                    ? l10n.keys_stored_in_1password
                    : l10n.keys_stored_in_vault(list.vault!),
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    ];
  }

  /// A failing slot, on the error container role (design "Material
  /// Expressive conformance").
  Widget _attentionRow(KeySlot slot) {
    return Builder(
      builder: (context) {
        final theme = Theme.of(context);
        final scheme = theme.colorScheme;
        final radius = (SegmentScope.maybeOf(context) ?? SegmentPosition.only)
            .radius();
        return Material(
          color: scheme.errorContainer,
          borderRadius: radius,
          clipBehavior: Clip.antiAlias,
          child: ListTile(
            key: KeysSettingsScreen.rowKey(slot.id),
            minTileHeight: 72,
            textColor: scheme.onErrorContainer,
            leading: TonalIcon(
              HermesIcons.warning,
              tone: (scheme.error, scheme.onError),
            ),
            title: Text(slot.name),
            subtitle: Text(
              keyRowStatus(context, slot, widget.now?.call() ?? DateTime.now()),
            ),
            trailing: Text(
              context.l10n.keys_fix,
              style: theme.textTheme.labelLarge?.copyWith(
                color: scheme.onErrorContainer,
              ),
            ),
            onTap: () => _open(slot),
          ),
        );
      },
    );
  }

  Widget _row(KeySlot slot) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final empty =
        slot.status == KeyStatus.missing ||
        slot.status == KeyStatus.needsSignIn;
    final checked =
        slot.status == KeyStatus.working ||
        slot.status == KeyStatus.setUntested;
    final status = keyRowStatus(
      context,
      slot,
      widget.now?.call() ?? DateTime.now(),
    );
    return ListTile(
      key: KeysSettingsScreen.rowKey(slot.id),
      minTileHeight: 72,
      leading: TonalIcon(
        keySlotIcon(slot),
        tone: empty
            ? (scheme.surfaceContainerHighest, scheme.onSurfaceVariant)
            : null,
      ),
      title: Text(slot.name),
      subtitle: Row(
        children: [
          if (checked) ...[
            Icon(HermesIcons.check, size: 16, color: scheme.primary),
            const SizedBox(width: HermesSpacing.xs),
          ],
          Flexible(child: Text(status)),
        ],
      ),
      trailing: switch (slot.status) {
        KeyStatus.needsSignIn => OutlinedButton(
          onPressed: () => _signIn(slot),
          child: Text(l10n.keys_sign_in),
        ),
        KeyStatus.missing => Text(
          l10n.keys_add,
          style: theme.textTheme.labelLarge?.copyWith(color: scheme.primary),
        ),
        _ => const Icon(HermesIcons.chevronRight),
      },
      onTap: switch (slot.status) {
        KeyStatus.needsSignIn => null,
        KeyStatus.missing => () => _replace(slot),
        _ => () => _open(slot),
      },
    );
  }
}

/// The leading icon for [slot]: a sign-in, an MCP server, a plugin or a
/// provider key.
IconData keySlotIcon(KeySlot slot) {
  if (slot.kind == KeyKind.signIn) return HermesIcons.login;
  return switch (slot.ownerKind) {
    KeyOwnerKind.mcp => HermesIcons.widgets,
    KeyOwnerKind.plugin => HermesIcons.extension,
    KeyOwnerKind.provider => HermesIcons.key,
  };
}

/// "Key rejected (401)" for a failing slot.
String keyRejectedLabel(BuildContext context, KeySlot slot) {
  final l10n = context.l10n;
  if (slot.kind == KeyKind.signIn) return l10n.keys_sign_in_failed;
  final code = slot.errorCode;
  return code == null ? l10n.keys_rejected : l10n.keys_rejected_code(code);
}

/// The row's status line, always in words (status is never colour-only).
String keyRowStatus(BuildContext context, KeySlot slot, DateTime now) {
  final l10n = context.l10n;
  final endsIn = slot.last4 == null ? null : l10n.keys_ends_in(slot.last4!);
  String join(String a, String? b) => b == null ? a : '$a · $b';
  switch (slot.status) {
    case KeyStatus.failing:
      final when = slot.lastChecked ?? slot.lastUsed;
      return join(
        keyRejectedLabel(context, slot),
        when == null ? null : formatActivityAge(l10n, when, now),
      );
    case KeyStatus.missing:
      return l10n.keys_no_key;
    case KeyStatus.needsSignIn:
      return l10n.keys_needs_sign_in;
    case KeyStatus.setUntested:
      return l10n.keys_set_untested;
    case KeyStatus.working:
      if (slot.kind == KeyKind.signIn) return l10n.keys_signed_in;
      // D8: a key still in .env says so.
      if (slot.source == KeySource.dotenv) {
        return join(l10n.keys_set_in_dotenv, endsIn);
      }
      return join(l10n.keys_working, endsIn);
    case KeyStatus.unknown:
      return join(l10n.keys_status_unknown, endsIn);
  }
}

/// The Settings row that opens [KeysSettingsScreen] on [connection]'s
/// gateway socket, which the page opens and closes itself.
class KeysSettingTile extends StatelessWidget {
  const KeysSettingTile({required this.connection, super.key});

  final SavedConnection connection;

  static const tileKey = Key('settings-keys');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return ListTile(
      key: tileKey,
      minTileHeight: 72,
      leading: const TonalIcon(HermesIcons.key),
      title: Text(l10n.keys_title),
      subtitle: Text(l10n.keys_setting_summary),
      trailing: const Icon(HermesIcons.chevronRight),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => _GatewayKeysPage(connection: connection),
        ),
      ),
    );
  }
}

class _GatewayKeysPage extends StatefulWidget {
  const _GatewayKeysPage({required this.connection});

  final SavedConnection connection;

  @override
  State<_GatewayKeysPage> createState() => _GatewayKeysPageState();
}

class _GatewayKeysPageState extends State<_GatewayKeysPage> {
  late final DesktopGatewayClient _gateway =
      DesktopGatewayClient.fromConnection(widget.connection);

  @override
  void dispose() {
    _gateway.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      KeysSettingsScreen(source: _gateway.keys);
}
