import 'package:material_ui/material_ui.dart';

import '../l10n/l10n.dart';
import '../theme/hermes_theme.dart';
import 'route_labels.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// A route's own failure row as `message.complete`'s `error_surface` carries
/// it (gateway `agent/error_surface.py`; openspec gemini-chat-routes GR11,
/// GR15): the one line the chat shows and the actions the row offers. Only
/// surfaces that name actions are route rows; others keep the plain reply.
@immutable
class RouteErrorSurface {
  const RouteErrorSurface({
    required this.code,
    required this.message,
    required this.actions,
  });

  static const retry = 'retry';
  static const changeModel = 'change_model';

  /// Where a chat message keeps its row (a plain map, so the message stays
  /// JSON-encodable).
  static const messageField = '_route_error';

  final String code;
  final String message;
  final List<String> actions;

  bool get offersRetry => actions.contains(retry);
  bool get offersChangeModel => actions.contains(changeModel);

  static RouteErrorSurface? tryParse(Object? raw) {
    if (raw is! Map) return null;
    final actions = [
      if (raw['actions'] is List)
        for (final action in raw['actions'] as List)
          if (action == retry || action == changeModel) action as String,
    ];
    final message = raw['message']?.toString().trim() ?? '';
    if (actions.isEmpty || message.isEmpty) return null;
    return RouteErrorSurface(
      code: raw['code']?.toString() ?? '',
      message: message,
      actions: List.unmodifiable(actions),
    );
  }

  Map<String, Object> toJson() => {
    'code': code,
    'message': message,
    'actions': actions,
  };

  /// Whether the reply [content] is only this failure's text (the gateway's
  /// error copy), so the row replaces the bubble instead of following it.
  bool coversReply(String content) {
    final text = content.trim();
    return text.isEmpty || text.contains(message);
  }
}

/// The chat's error row for a route failure: the gateway's line, Retry and
/// a Change model button that opens the model sheet. The chat never moves
/// to another model by itself; the owner picks one.
class RouteErrorRow extends StatelessWidget {
  const RouteErrorRow({
    required this.error,
    this.onRetry,
    this.onChangeModel,
    super.key,
  });

  final RouteErrorSurface error;
  final VoidCallback? onRetry;
  final VoidCallback? onChangeModel;

  static const retryKey = Key('route-error-retry');
  static const changeModelKey = Key('route-error-change-model');

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final l10n = context.l10n;
    // Text buttons take the container's ink: primary on errorContainer does
    // not reach 4.5:1 in every scheme.
    final buttonStyle = TextButton.styleFrom(
      foregroundColor: scheme.onErrorContainer,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.symmetric(vertical: HermesSpacing.xs),
        padding: const EdgeInsets.fromLTRB(
          HermesSpacing.md,
          HermesSpacing.md,
          HermesSpacing.sm,
          HermesSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: scheme.errorContainer,
          borderRadius: HermesRadius.card,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(HermesIcons.error, color: scheme.onErrorContainer),
                const SizedBox(width: HermesSpacing.sm),
                Expanded(
                  child: Text(
                    localizedRouteReason(l10n, error.message),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: scheme.onErrorContainer,
                    ),
                  ),
                ),
              ],
            ),
            OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: HermesSpacing.xs,
              children: [
                if (error.offersRetry)
                  TextButton(
                    key: retryKey,
                    style: buttonStyle,
                    onPressed: onRetry,
                    child: Text(l10n.retry),
                  ),
                if (error.offersChangeModel)
                  TextButton(
                    key: changeModelKey,
                    style: buttonStyle,
                    onPressed: onChangeModel,
                    child: Text(l10n.route_error_change_model),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
