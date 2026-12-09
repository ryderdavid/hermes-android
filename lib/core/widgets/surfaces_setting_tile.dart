import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../surfaces/surfaces_preference.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// The Settings switch for "Let Hermes show interactive cards".
///
/// It decides whether the app advertises UI surfaces to the gateway. The
/// change applies from the next connection.
class SurfacesSettingTile extends StatefulWidget {
  const SurfacesSettingTile({super.key});

  @override
  State<SurfacesSettingTile> createState() => _SurfacesSettingTileState();
}

class _SurfacesSettingTileState extends State<SurfacesSettingTile> {
  SurfacesPreferenceStore? _store;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final store = await SurfacesPreferenceStore.open();
    store.read();
    if (mounted) setState(() => _store = store);
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    return ValueListenableBuilder<bool>(
      valueListenable: surfacesEnabled,
      builder: (context, enabled, _) => SwitchListTile(
        key: const Key('settings-ui-surfaces'),
        secondary: const TonalIcon(HermesIcons.dashboardCustomize),
        title: Text(context.l10n.surfaces_setting_title),
        subtitle: Text(context.l10n.surfaces_setting_subtitle),
        value: enabled,
        onChanged: store == null ? null : (on) => unawaited(store.save(on)),
      ),
    );
  }
}
