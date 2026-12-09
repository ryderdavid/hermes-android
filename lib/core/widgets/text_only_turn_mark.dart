import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';

/// One line of secondary text under the reply of a turn a local model
/// served (surface-guardrails-and-baseline, design GB-D4): its surface calls
/// were refused, so the reply is text only and a missing card does not read
/// as a bug.
class TextOnlyTurnMark extends StatelessWidget {
  const TextOnlyTurnMark({this.inset = HermesSpacing.lg, super.key});

  /// Start and end inset, so the line starts where the reply's text does.
  final double inset;

  static const textKey = Key('text-only-turn-mark');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: EdgeInsetsDirectional.fromSTEB(
        inset,
        0,
        inset,
        HermesSpacing.sm,
      ),
      child: Text(
        context.l10n.text_only_turn_mark,
        key: textKey,
        style: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}
