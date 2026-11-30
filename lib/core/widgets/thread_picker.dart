import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/agent_thread.dart';
import '../services/agent_threads_controller.dart';
import '../services/thread_wire.dart';
import 'kanban_thread_row.dart';
import 'thread_state.dart';

/// Drops the chat's thread menu right below the app bar (design D4): live
/// rows, a slots/connection footer and Manage, over a scrim.
Future<void> showThreadPicker(
  BuildContext context, {
  required AgentThreadsController controller,
  required double top,
  required String connectionLabel,
  required ValueChanged<AgentThread> onOpenThread,
  required VoidCallback onManage,
  ValueChanged<KanbanThread>? onOpenKanban,
}) {
  unawaited(controller.refreshStatus());
  // Kanban cards move on the board with no event to this chat.
  unawaited(controller.refreshKanban());
  final l10n = context.l10n;
  return Navigator.of(context, rootNavigator: true).push(
    _ThreadPickerRoute(
      threads: controller,
      top: top,
      connectionLabel: connectionLabel,
      onOpenThread: onOpenThread,
      onOpenKanban: onOpenKanban,
      onManage: onManage,
      semanticsLabel: l10n.threads_title,
      scrimColor: Theme.of(context).colorScheme.scrim.withValues(alpha: 0.32),
      reducedMotion: MediaQuery.disableAnimationsOf(context),
    ),
  );
}

class _ThreadPickerRoute extends PopupRoute<void> {
  _ThreadPickerRoute({
    required this.threads,
    required this.top,
    required this.connectionLabel,
    required this.onOpenThread,
    required this.onOpenKanban,
    required this.onManage,
    required this.semanticsLabel,
    required this.scrimColor,
    required this.reducedMotion,
  });

  final AgentThreadsController threads;
  final double top;
  final String connectionLabel;
  final ValueChanged<AgentThread> onOpenThread;
  final ValueChanged<KanbanThread>? onOpenKanban;
  final VoidCallback onManage;
  final bool reducedMotion;
  final Color scrimColor;

  /// Names the menu for screen readers (`threads_title`).
  final String semanticsLabel;

  @override
  Color get barrierColor => scrimColor;

  @override
  bool get barrierDismissible => true;

  @override
  String get barrierLabel => semanticsLabel;

  @override
  Duration get transitionDuration =>
      Duration(milliseconds: reducedMotion ? 0 : 280);

  @override
  Duration get reverseTransitionDuration =>
      Duration(milliseconds: reducedMotion ? 0 : 180);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final scheme = Theme.of(context).colorScheme;
    final height = MediaQuery.sizeOf(context).height;
    final content = Stack(
      children: [
        Positioned(
          top: top,
          left: 8,
          right: 8,
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: semanticsLabel,
            child: Material(
              key: const Key('thread-picker'),
              color: scheme.surfaceContainerHigh,
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              clipBehavior: Clip.antiAlias,
              child: ListenableBuilder(
                listenable: threads,
                builder: (context, _) {
                  final used = threads.slotsInUse;
                  final limit = threads.slotLimit;
                  final footer = [
                    if (used != null && limit != null)
                      context.l10n.thread_picker_slots(used, limit),
                    connectionLabel,
                  ].join(' · ');
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ConstrainedBox(
                        constraints: BoxConstraints(maxHeight: height * 0.6),
                        child: ListView.builder(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          itemCount:
                              threads.threads.length +
                              threads.kanbanThreads.length,
                          itemBuilder: (context, index) {
                            final delegates = threads.threads.length;
                            if (index >= delegates) {
                              final card =
                                  threads.kanbanThreads[index - delegates];
                              return KanbanThreadTile(
                                thread: card,
                                keyPrefix: 'thread-picker-kanban',
                                minTileHeight: 60,
                                onTap: () {
                                  Navigator.of(context).pop();
                                  onOpenKanban?.call(card);
                                },
                              );
                            }
                            final thread = threads.threads[index];
                            return ListTile(
                              key: ValueKey<String>(
                                'thread-picker-row-${thread.id}',
                              ),
                              minTileHeight: 60,
                              leading: ThreadStateIcon(thread.state, size: 20),
                              title: Text(
                                threadGoalLabel(context, thread.goal),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                threadMetaLine(
                                  context,
                                  thread,
                                  now: threads.now,
                                ),
                              ),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () {
                                Navigator.of(context).pop();
                                onOpenThread(thread);
                              },
                            );
                          },
                        ),
                      ),
                      const Divider(height: 1),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                footer,
                                key: const Key('thread-picker-footer'),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            TextButton(
                              key: const Key('thread-picker-manage'),
                              onPressed: () {
                                Navigator.of(context).pop();
                                onManage();
                              },
                              child: Text(context.l10n.thread_picker_manage),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
    if (reducedMotion) {
      return FadeTransition(opacity: animation, child: content);
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
    );
    return AnimatedBuilder(
      animation: curved,
      builder: (context, child) => FadeTransition(
        opacity: curved,
        child: Transform.scale(
          scaleY: 0.96 + 0.04 * curved.value,
          alignment: Alignment.topCenter,
          child: child,
        ),
      ),
      child: content,
    );
  }
}
