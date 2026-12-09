import 'package:material_ui/material_ui.dart';
import 'package:flutter/semantics.dart';

import '../../l10n/l10n.dart';
import '../../theme/hermes_theme.dart';
import '../../widgets/approval_notice.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// One open workspace: a surface shown large, beside or over the chat.
class SurfaceWorkspace {
  const SurfaceWorkspace({
    required this.id,
    required this.title,
    required this.builder,
    this.actionsBuilder,
    this.onTitleLongPress,
    this.titleSemanticsActions,
    this.chatDrawer = false,
  });

  /// The surface id. Opening another id replaces this workspace.
  final String id;
  final String title;

  /// Builds the workspace body. Whatever state it creates lives until the
  /// workspace is closed, across every layout change.
  final WidgetBuilder builder;

  /// Existing actions of what is shown (an artifact's Download and Share),
  /// placed in the pane's bar beside its close.
  final List<Widget> Function(BuildContext context)? actionsBuilder;

  /// Opens what is shown's own actions (an artifact's actions sheet) from
  /// a long press on the title, without a permanent button in the bar.
  final VoidCallback? onTitleLongPress;

  /// The same actions for a screen reader, on the title.
  final Map<CustomSemanticsAction, VoidCallback>? titleSemanticsActions;

  /// Shows the chat in a drawer over this workspace at every width instead
  /// of covering or splitting it (a canvas: openspec
  /// `android-canvas-chat-drawer`), when the host has a
  /// [SurfaceWorkspaceHost.chatDrawerBuilder].
  final bool chatDrawer;
}

/// Holds what the workspace host shows. Create it above the widget that
/// switches layout (in the chat screen's state), so folding, unfolding,
/// rotating and resizing never recreate the open workspace.
class SurfaceWorkspaceController extends ChangeNotifier {
  SurfaceWorkspace? _current;
  GlobalKey _contentKey = GlobalKey(debugLabel: 'surface-workspace');
  double _chatFraction = defaultChatFraction;

  /// The share of the width the chat takes when first split.
  static const double defaultChatFraction = 0.45;

  SurfaceWorkspace? get current => _current;
  bool get isOpen => _current != null;

  /// Keeps the workspace body's element, and with it any platform view,
  /// when the host moves it between the full-screen and the split layout.
  GlobalKey get contentKey => _contentKey;

  /// Where the owner left the divider, as the chat's share of the width.
  /// Kept in memory for as long as this controller lives.
  double get chatFraction => _chatFraction;
  set chatFraction(double value) {
    final next = value.clamp(0.0, 1.0);
    if (next == _chatFraction) return;
    _chatFraction = next;
    notifyListeners();
  }

  void open(SurfaceWorkspace workspace) {
    // Another surface gets a fresh body; the same one keeps its state.
    if (_current?.id != workspace.id) {
      _contentKey = GlobalKey(debugLabel: 'surface-workspace');
    }
    _current = workspace;
    notifyListeners();
  }

  void close() {
    if (_current == null) return;
    _current = null;
    notifyListeners();
  }
}

/// Shows [child] (the chat) and, when [controller] has one, a workspace.
///
/// Below [splitBreakpoint] of window width the workspace covers the whole
/// host with a close button, and system Back closes it. At or above it the
/// host is two panes with a draggable divider. Both layouts place the same
/// keyed subtrees, so crossing the breakpoint moves the chat and the
/// workspace instead of rebuilding them.
class SurfaceWorkspaceHost extends StatefulWidget {
  const SurfaceWorkspaceHost({
    required this.controller,
    required this.child,
    this.fullScreenFooterBuilder,
    this.chatDrawerBuilder,
    this.onChatDrawerBack,
    this.parkedBuilder,
    super.key,
  });

  final SurfaceWorkspaceController controller;
  final Widget child;

  /// Built under the workspace when it covers the chat: the chat's own
  /// composer and the reply to a message sent from there (openspec
  /// `contextual-visual-replies`, D11). Beside the chat it is not needed:
  /// the chat's composer is on screen.
  final WidgetBuilder? fullScreenFooterBuilder;

  /// Builds the chat drawer around [canvas] (the workspace body) for a
  /// workspace with [SurfaceWorkspace.chatDrawer]: the canvas keeps its
  /// size whatever the drawer does.
  final Widget Function(BuildContext context, Widget canvas)? chatDrawerBuilder;

  /// System Back over a drawer workspace. Returns whether it was taken (the
  /// keyboard hidden, a dialog closed or the drawer collapsed); otherwise
  /// the workspace closes.
  final bool Function()? onChatDrawerBack;

  /// Built beside the chat while no workspace is open, for something to
  /// keep offstage: a closed workspace's page waiting out its grace
  /// (`T1HostPool.buildParked`, placement rule W3). Opening a workspace
  /// stops building it, in the same frame, so the workspace can take back
  /// what it keeps.
  final WidgetBuilder? parkedBuilder;

  /// Whether [workspace] is shown with the chat drawer by this host.
  bool drawsChatDrawer(SurfaceWorkspace? workspace) =>
      workspace != null && workspace.chatDrawer && chatDrawerBuilder != null;

  /// Window width from which the chat and the workspace sit side by side.
  static const double splitBreakpoint = 840;
  static const double minChatWidth = 320;
  static const double minWorkspaceWidth = 360;

  /// The divider's touch target.
  static const double handleExtent = 48;

  /// The gap between the panes that the divider line is drawn in.
  static const double gutter = 16;

  /// Whether an open workspace sits beside the chat ([hostWidth] wide host
  /// in a [windowWidth] wide window) rather than covering it.
  static bool showsChatBeside({
    required double windowWidth,
    required double hostWidth,
  }) =>
      windowWidth >= splitBreakpoint &&
      hostWidth >= minChatWidth + minWorkspaceWidth + gutter;

  @override
  State<SurfaceWorkspaceHost> createState() => _SurfaceWorkspaceHostState();
}

class _SurfaceWorkspaceHostState extends State<SurfaceWorkspaceHost> {
  final GlobalKey _chatKey = GlobalKey(debugLabel: 'workspace-host-chat');

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => LayoutBuilder(builder: _layout),
    );
  }

  Widget _layout(BuildContext context, BoxConstraints constraints) {
    final controller = widget.controller;
    final workspace = controller.current;
    final chat = KeyedSubtree(key: _chatKey, child: widget.child);
    if (workspace == null) {
      final parked = widget.parkedBuilder;
      if (parked == null) return chat;
      return Stack(
        fit: StackFit.expand,
        children: [
          chat,
          Builder(builder: parked),
        ],
      );
    }

    final content = KeyedSubtree(
      key: controller.contentKey,
      child: Builder(builder: workspace.builder),
    );
    final drawer = widget.chatDrawerBuilder;
    if (workspace.chatDrawer && drawer != null) {
      // The canvas is laid out once at full size under the chat drawer, at
      // every width (openspec android-canvas-chat-drawer, D1, D2).
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (didPop) return;
          if (widget.onChatDrawerBack?.call() ?? false) return;
          controller.close();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            Offstage(child: chat),
            _WorkspacePane(
              key: const Key('workspace-fullscreen'),
              title: workspace.title,
              fullScreen: true,
              resizeForKeyboard: false,
              onClose: controller.close,
              actions: workspace.actionsBuilder,
              onTitleLongPress: workspace.onTitleLongPress,
              titleSemanticsActions: workspace.titleSemanticsActions,
              child: Builder(builder: (context) => drawer(context, content)),
            ),
          ],
        ),
      );
    }

    final width = constraints.maxWidth;
    final split = SurfaceWorkspaceHost.showsChatBeside(
      windowWidth: MediaQuery.sizeOf(context).width,
      hostWidth: width,
    );

    if (!split) {
      return PopScope<Object?>(
        canPop: false,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) controller.close();
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Kept alive underneath, not drawn and not reachable.
            Offstage(child: chat),
            _WorkspacePane(
              key: const Key('workspace-fullscreen'),
              title: workspace.title,
              fullScreen: true,
              onClose: controller.close,
              actions: workspace.actionsBuilder,
              onTitleLongPress: workspace.onTitleLongPress,
              titleSemanticsActions: workspace.titleSemanticsActions,
              footerBuilder: widget.fullScreenFooterBuilder,
              child: content,
            ),
          ],
        ),
      );
    }

    final maxChat =
        width -
        SurfaceWorkspaceHost.minWorkspaceWidth -
        SurfaceWorkspaceHost.gutter;
    final chatWidth = (width * controller.chatFraction).clamp(
      SurfaceWorkspaceHost.minChatWidth,
      maxChat,
    );
    final rtl = Directionality.of(context) == TextDirection.rtl;

    void moveTo(double nextChatWidth) {
      controller.chatFraction =
          nextChatWidth.clamp(SurfaceWorkspaceHost.minChatWidth, maxChat) /
          width;
    }

    return Stack(
      key: const Key('workspace-split'),
      fit: StackFit.expand,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(
              key: const Key('workspace-chat-pane'),
              width: chatWidth,
              child: chat,
            ),
            // The gap is the theme's surface with a hairline in its
            // outline colour, not whatever lies behind the window.
            SizedBox(
              key: const Key('workspace-gutter'),
              width: SurfaceWorkspaceHost.gutter,
              child: ColoredBox(
                color: Theme.of(context).colorScheme.surface,
                child: Center(
                  child: VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                ),
              ),
            ),
            Expanded(
              child: _WorkspacePane(
                key: const Key('workspace-pane'),
                title: workspace.title,
                fullScreen: false,
                onClose: controller.close,
                actions: workspace.actionsBuilder,
                onTitleLongPress: workspace.onTitleLongPress,
                titleSemanticsActions: workspace.titleSemanticsActions,
                child: content,
              ),
            ),
          ],
        ),
        PositionedDirectional(
          start:
              chatWidth +
              SurfaceWorkspaceHost.gutter / 2 -
              SurfaceWorkspaceHost.handleExtent / 2,
          top: 0,
          bottom: 0,
          width: SurfaceWorkspaceHost.handleExtent,
          child: _DividerHandle(
            percent: (chatWidth / width * 100).round(),
            stepPercent: (48 / width * 100).round(),
            onDrag: (dx) => moveTo(chatWidth + (rtl ? -dx : dx)),
            onStep: (steps) => moveTo(chatWidth + steps * 48),
          ),
        ),
      ],
    );
  }
}

class _WorkspacePane extends StatelessWidget {
  const _WorkspacePane({
    required this.title,
    required this.fullScreen,
    required this.onClose,
    required this.child,
    this.actions,
    this.onTitleLongPress,
    this.titleSemanticsActions,
    this.footerBuilder,
    this.resizeForKeyboard = true,
    super.key,
  });

  final String title;
  final bool fullScreen;

  /// The chat drawer reads the keyboard inset itself, so the body keeps its
  /// size when the keyboard opens.
  final bool resizeForKeyboard;
  final VoidCallback onClose;
  final Widget child;
  final List<Widget> Function(BuildContext context)? actions;
  final VoidCallback? onTitleLongPress;
  final Map<CustomSemanticsAction, VoidCallback>? titleSemanticsActions;
  final WidgetBuilder? footerBuilder;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = title.trim().isEmpty ? l10n.surface_untitled : title.trim();
    final close = IconButton(
      key: const Key('workspace-close'),
      icon: const Icon(HermesIcons.close),
      tooltip: l10n.workspace_close,
      onPressed: onClose,
    );
    final text = Text(label, maxLines: 1, overflow: TextOverflow.ellipsis);
    final longPress = onTitleLongPress;
    final heading = longPress == null && titleSemanticsActions == null
        ? text
        : Semantics(
            key: const Key('workspace-title'),
            customSemanticsActions: titleSemanticsActions,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onLongPress: longPress,
              child: text,
            ),
          );
    final extra = actions?.call(context) ?? const <Widget>[];
    final footer = footerBuilder;
    return Scaffold(
      // The chat pane owns the keyboard inset in the split layout.
      resizeToAvoidBottomInset: fullScreen && resizeForKeyboard,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        leading: fullScreen ? close : null,
        titleSpacing: fullScreen ? 0 : HermesSpacing.lg,
        title: heading,
        actions: fullScreen
            ? (extra.isEmpty ? null : extra)
            : [...extra, close],
      ),
      body: HeaderNoticeArea(
        child: footer == null
            ? child
            : Column(
                children: [
                  Expanded(child: child),
                  KeyedSubtree(
                    key: const Key('workspace-footer'),
                    child: Builder(builder: footer),
                  ),
                ],
              ),
      ),
    );
  }
}

/// The grab handle between the panes: 48dp wide, draggable, and adjustable
/// by a screen reader.
class _DividerHandle extends StatelessWidget {
  const _DividerHandle({
    required this.percent,
    required this.stepPercent,
    required this.onDrag,
    required this.onStep,
  });

  final int percent;
  final int stepPercent;
  final ValueChanged<double> onDrag;
  final ValueChanged<int> onStep;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      key: const Key('workspace-divider'),
      container: true,
      slider: true,
      label: context.l10n.workspace_divider_label,
      value: '$percent%',
      increasedValue: '${(percent + stepPercent).clamp(0, 100)}%',
      decreasedValue: '${(percent - stepPercent).clamp(0, 100)}%',
      onIncrease: () => onStep(1),
      onDecrease: () => onStep(-1),
      child: MouseRegion(
        cursor: SystemMouseCursors.resizeColumn,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onHorizontalDragUpdate: (details) => onDrag(details.delta.dx),
          child: Center(
            child: Container(
              width: 4,
              height: 48,
              decoration: BoxDecoration(
                color: scheme.outline,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
