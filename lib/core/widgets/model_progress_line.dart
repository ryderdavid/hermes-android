import 'package:material_ui/material_ui.dart';
import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:intl/intl.dart';

import '../expressive/loading.dart';
import '../services/model_progress.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// "Loading Gemma 4 26B · 42%" or "Reading your message" in the reply's own
/// spot before its first token (hmy-zl8d), over a Material 3 Expressive wavy
/// progress bar. Loading is determinate with a percent. Reading is
/// determinate with a percent once the gateway reports how far LM Studio has
/// read (hmy-i8xn); until then (or on an older gateway) it is indeterminate with
/// no percent. While reading, the chat history's size shows when the app
/// knows it. The first token replaces the line.
class ModelProgressLine extends StatelessWidget {
  const ModelProgressLine({
    super.key,
    required this.progress,
    this.historyTokens,
    this.inset = 16,
  });

  final ModelProgress progress;

  /// Tokens of chat history the model is reading, when known.
  final int? historyTokens;

  /// Start inset, matching the reply text.
  final double inset;

  static const lineKey = Key('model-progress-line');

  /// What the line says, without the percent.
  static String labelOf(BuildContext context, ModelProgress progress) {
    final l10n = context.l10n;
    return switch (progress.phase) {
      ModelProgressPhase.load => switch (progress.model) {
        final String model => l10n.model_progress_loading(model),
        null => l10n.model_progress_loading_model,
      },
      ModelProgressPhase.read => l10n.model_progress_reading,
    };
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final label = labelOf(context, progress);
    final determinate = progress.hasPercent;
    final percent = determinate
        ? l10n.model_progress_percent(progress.percent)
        : null;
    final tokens = historyTokens;
    final caption = progress.phase == ModelProgressPhase.read && tokens != null
        ? l10n.model_progress_history(
            NumberFormat.decimalPattern(
              Localizations.localeOf(context).toString(),
            ).format(tokens),
          )
        : null;
    return Padding(
      key: lineKey,
      padding: EdgeInsetsDirectional.fromSTEB(inset, 8, inset, 8),
      child: Semantics(
        container: true,
        liveRegion: true,
        label: percent == null ? label : '$label · $percent',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHigh,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      progress.phase == ModelProgressPhase.load
                          ? HermesIcons.memory
                          : HermesIcons.notes,
                      size: 16,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w500,
                        color: scheme.onSurface,
                      ),
                    ),
                  ),
                  if (percent != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      percent,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 8),
              WavyProgressIndicator(
                value: determinate ? progress.progress : null,
                animate:
                    !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
                trackColor: scheme.surfaceContainerHighest,
              ),
              if (caption != null) ...[
                const SizedBox(height: 8),
                Text(
                  caption,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// The quiet line under a finished reply from a local model: "Gemma 4 26B ·
/// loaded in 18 s · read in 9 s · 24 tokens/s", or "already loaded · read in
/// 1 s · 26 tokens/s" (hmy-zl8d). Parts the gateway did not send are left
/// out.
class ModelTimingLine extends StatelessWidget {
  const ModelTimingLine({super.key, required this.timings, this.inset = 16});

  final ModelTurnTimings timings;
  final double inset;

  static const lineKey = Key('model-timing-line');

  /// The line's text, or null when there is nothing to say.
  static String? textOf(BuildContext context, ModelTurnTimings timings) {
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    String seconds(double value) => value < 1
        ? NumberFormat('0.#', locale).format(value)
        : NumberFormat('0', locale).format(value.round());
    final parts = <String>[
      if (timings.coldStart) ...[
        ?timings.model,
        if (timings.loadSeconds case final double load)
          l10n.model_timing_loaded_in(seconds(load)),
      ] else
        l10n.model_timing_already_loaded,
      if (timings.readSeconds case final double read)
        l10n.model_timing_read_in(seconds(read)),
      if (timings.tokensPerSecond case final double rate)
        l10n.model_timing_tokens_per_second(
          NumberFormat('0', locale).format(rate.round()),
        ),
    ];
    if (timings.isEmpty) return null;
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final text = textOf(context, timings);
    if (text == null) return const SizedBox.shrink();
    final theme = Theme.of(context);
    final color = theme.colorScheme.onSurfaceVariant;
    return Padding(
      key: lineKey,
      padding: EdgeInsetsDirectional.fromSTEB(inset, 2, inset, 4),
      child: Row(
        children: [
          Icon(HermesIcons.schedule, size: 14, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              style: theme.textTheme.bodySmall?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

/// A chat's mark in a list with a progress ring around it while its model
/// loads (hmy-zl8d) or reads the prompt with a known percent (hmy-i8xn).
class ModelLoadingRing extends StatelessWidget {
  const ModelLoadingRing({
    super.key,
    required this.sessionId,
    required this.size,
    required this.child,
    this.registry,
  });

  final String sessionId;
  final double size;
  final Widget child;
  final ModelProgressRegistry? registry;

  static const ringKey = Key('model-loading-ring');

  @override
  Widget build(BuildContext context) {
    final source = registry ?? modelProgress;
    return ListenableBuilder(
      listenable: source,
      builder: (context, child) {
        final progress = source.of(sessionId);
        if (progress == null || !progress.hasPercent) {
          return child!;
        }
        final scheme = Theme.of(context).colorScheme;
        return SizedBox.square(
          dimension: size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Padding(padding: const EdgeInsets.all(4), child: child),
              SizedBox.square(
                key: ringKey,
                dimension: size,
                child: CircularProgressIndicator(
                  value: progress.progress,
                  strokeWidth: 3,
                  color: scheme.primary,
                  backgroundColor: scheme.surfaceContainerHighest,
                  strokeCap: StrokeCap.round,
                ),
              ),
            ],
          ),
        );
      },
      child: child,
    );
  }
}

/// A chat row's subtitle: "Loading Gemma 4 26B · 65%" while the chat's model
/// loads (hmy-zl8d), "Reading your message · 42%" while it reads with a known
/// percent (hmy-i8xn), otherwise [child].
class ModelLoadingSubtitle extends StatelessWidget {
  const ModelLoadingSubtitle({
    super.key,
    required this.sessionId,
    required this.child,
    this.style,
    this.registry,
  });

  final String sessionId;
  final Widget child;
  final TextStyle? style;
  final ModelProgressRegistry? registry;

  static const subtitleKey = Key('model-loading-subtitle');

  @override
  Widget build(BuildContext context) {
    final source = registry ?? modelProgress;
    return ListenableBuilder(
      listenable: source,
      builder: (context, child) {
        final progress = source.of(sessionId);
        if (progress == null || !progress.hasPercent) {
          return child!;
        }
        final l10n = context.l10n;
        return Text(
          '${ModelProgressLine.labelOf(context, progress)} · '
          '${l10n.model_progress_percent(progress.percent)}',
          key: subtitleKey,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: (style ?? const TextStyle()).copyWith(
            color: Theme.of(context).colorScheme.primary,
          ),
        );
      },
      child: child,
    );
  }
}
