import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The developer switch for the surface inspector, shown in Settings → About
/// beside the message-metadata toggle.
class SurfaceInspectorSettingTile extends StatefulWidget {
  const SurfaceInspectorSettingTile({super.key});

  @override
  State<SurfaceInspectorSettingTile> createState() =>
      _SurfaceInspectorSettingTileState();
}

class _SurfaceInspectorSettingTileState
    extends State<SurfaceInspectorSettingTile> {
  SurfaceInspectorPreferenceStore? _store;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final store = await SurfaceInspectorPreferenceStore.open();
    store.read();
    if (mounted) setState(() => _store = store);
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: ValueListenableBuilder<bool>(
        valueListenable: surfaceInspectorEnabled,
        builder: (context, enabled, _) => SwitchListTile(
          key: const Key('settings-surface-inspector'),
          secondary: TonalIcon(
            HermesIcons.dataObject,
            tone: (scheme.secondaryContainer, scheme.onSecondaryContainer),
          ),
          title: Text(context.l10n.surface_inspector_setting_title),
          subtitle: Text(context.l10n.surface_inspector_setting_subtitle),
          value: enabled,
          onChanged: store == null ? null : (on) => unawaited(store.save(on)),
        ),
      ),
    );
  }
}
