import 'package:material_3_expressive/material_3_expressive.dart'
    show M3EAppBar, M3EAppBarVariant;
import 'package:material_ui/material_ui.dart';

/// The Material 3 Expressive large flexible top app bar for a page
/// (design D6): material_3_expressive's [M3EAppBar.top] in its
/// [M3EAppBarVariant.largeFlexible] variant, for `Scaffold.appBar`. The
/// emphasized headline collapses to the small bar as the page scrolls.
///
/// Two things are set here rather than left to the library:
/// - The back button is the framework's [BackButton], shown when the route
///   can be dismissed (as [AppBar] does), so a page pushed as a route has
///   one and a page shown as a shell destination does not. The library's
///   implied back button has no accessibility label.
/// - The headline stays on one line and scales down to fit. The library
///   lets an expanded title wrap but keeps the bar's height, so a second
///   line would overflow it.
M3EAppBar largeFlexibleAppBar(
  BuildContext context, {
  required String title,
  List<Widget>? actions,
}) {
  final canDismiss = ModalRoute.of(context)?.impliesAppBarDismissal ?? false;
  return M3EAppBar.top(
    variant: M3EAppBarVariant.largeFlexible,
    leading: canDismiss ? const BackButton() : null,
    title: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: AlignmentDirectional.centerStart,
      child: Text(title, maxLines: 1),
    ),
    actions: actions,
  );
}
