import 'package:a2ui_flutter/a2ui_flutter.dart' show ComponentProps;
import 'package:material_ui/material_ui.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/reply_footer.dart' show formatReplyTimestamp;

/// Where a quantitative component's numbers come from (catalog 1.1,
/// openspec `hermes-catalog-v1-1`, C3-D2).
enum HermesProvenance {
  measured,
  estimated,
  illustrative;

  static HermesProvenance? parse(Object? raw) => switch (raw) {
    'measured' => measured,
    'estimated' => estimated,
    'illustrative' => illustrative,
    _ => null,
  };

  /// Drawn dashed and labelled: an estimate or an illustration.
  bool get isEstimate => this != measured;

  /// The word on the chip and in the legend.
  String word(AppLocalizations l10n) => switch (this) {
    measured => '',
    estimated => l10n.surface_provenance_estimate,
    illustrative => l10n.surface_provenance_illustration,
  };

  /// The word a screen reader is told.
  String spoken(AppLocalizations l10n) => switch (this) {
    measured => '',
    estimated => l10n.surface_a11y_estimated,
    illustrative => l10n.surface_a11y_illustrative,
  };
}

/// An ISO 8601 date, or date and time, as `as_of` may carry. Anything else
/// is a label and is shown as written.
final _isoTime = RegExp(
  r'^\d{4}-\d{2}-\d{2}'
  r'([T ]\d{2}:\d{2}(:\d{2}(\.\d+)?)?(Z|[+-]\d{2}(:?\d{2})?)?)?$',
);

/// [asOf] for the chip: a timestamp in the device's locale and time zone,
/// a date alone as a date, a label as written.
String hermesAsOfText(BuildContext context, String asOf, {DateTime? now}) {
  final raw = asOf.trim();
  final time = _isoTime.hasMatch(raw) ? DateTime.tryParse(raw) : null;
  if (time == null) return raw;
  final locale = Localizations.localeOf(context).toLanguageTag();
  final current = now ?? DateTime.now();
  if (raw.length == 10) {
    return MaterialLocalizations.of(context).formatMediumDate(time);
  }
  return formatReplyTimestamp(time, current, locale);
}

/// The facts of a quantitative component's footer chip: its unit, when it
/// was read, and which kinds of estimate it shows. A component written
/// under catalog version 1 has no provenance: its chip says so.
class HermesSourceNote {
  const HermesSourceNote({
    required this.provenance,
    this.unit,
    this.asOf,
    this.estimates = const {},
  });

  /// From a `Chart`, `Metric` or `Sparkline`'s props. [series] are a
  /// chart's per-series provenances, already resolved against the chart's.
  factory HermesSourceNote.of(
    ComponentProps props, {
    Iterable<HermesProvenance?> series = const [],
  }) {
    final provenance = HermesProvenance.parse(props.string('provenance'));
    final kinds = {
      for (final one in series.isEmpty ? [provenance] : series)
        if (one != null && one.isEstimate) one,
    };
    String? text(String key) {
      final value = props.string(key)?.trim();
      return value == null || value.isEmpty ? null : value;
    }

    return HermesSourceNote(
      provenance: provenance,
      unit: text('unit'),
      asOf: text('as_of'),
      // In the order the enum gives, so the chip reads the same each time.
      estimates: {
        for (final kind in HermesProvenance.values)
          if (kinds.contains(kind)) kind,
      },
    );
  }

  /// `null` for a component written without provenance (catalog version 1).
  final HermesProvenance? provenance;
  final String? unit;
  final String? asOf;

  /// The kinds of estimate drawn, none when everything is measured.
  final Set<HermesProvenance> estimates;

  List<String> _parts(BuildContext context, {required bool spoken}) {
    final l10n = context.l10n;
    return [
      ?unit,
      if (asOf case final String asOf) hermesAsOfText(context, asOf),
      if (provenance == null)
        l10n.surface_source_not_stated
      else
        for (final kind in estimates)
          spoken ? kind.spoken(l10n) : kind.word(l10n),
    ];
  }

  /// The chip's text: `unit · time · estimate`.
  String label(BuildContext context) =>
      _parts(context, spoken: false).join(' · ');

  /// The same facts for a screen reader.
  String spokenLabel(BuildContext context) =>
      _parts(context, spoken: true).join(', ');
}

/// The footer chip under a `Chart`, `Metric` or `Sparkline`: drawn as an
/// M3 assist chip that does nothing when tapped, `labelSmall` in
/// `onSurfaceVariant` on `surfaceContainerHigh`, fully rounded. It is built
/// from a decorated box rather than [Chip] so that in a narrow tile its text
/// wraps instead of being cut off. Its text is read as part of the
/// component's own label, so the chip itself is left out of semantics.
class HermesSourceChip extends StatelessWidget {
  const HermesSourceChip(this.note, {super.key});

  final HermesSourceNote note;

  static const chipKey = Key('surface-source-chip');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: ExcludeSemantics(
        child: DecoratedBox(
          key: chipKey,
          decoration: BoxDecoration(
            color: scheme.surfaceContainerHigh,
            borderRadius: const BorderRadius.all(
              Radius.circular(HermesRadius.xxl),
            ),
          ),
          child: Padding(
            // Deviation (catalog v1.1 design.md): a status label, not a
            // control, so it is lower than the M3 chip's 32dp and fully
            // rounded where the app's tappable chips have 8dp corners.
            padding: const EdgeInsets.symmetric(
              horizontal: HermesSpacing.md,
              vertical: 6,
            ),
            child: Text(
              note.label(context),
              style: theme.textTheme.labelSmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
