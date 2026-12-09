import 'package:flutter/material.dart';

import '../l10n/l10n.dart';
import '../models/hermes_project.dart';
import '../models/session.dart';
import '../theme/hermes_icons.dart';
import '../theme/hermes_theme.dart';
import 'floating_composer.dart';

/// Identifies Home's composer field in the dock.
const Key kHomeDockComposeKey = Key('home-dock-compose');

/// Identifies Home's search button in the dock.
const Key kHomeDockSearchKey = Key('home-dock-search');

/// Home's bottom dock (OpenSpec app-shell-polish, "Home dock"): a wide
/// composer field that starts a new chat, and a round search button. It sits
/// low, where the thumb is, and replaces Home's floating action button.
///
/// Hermes's own pattern, recorded as a deviation: M3E's nearest parts are
/// the search bar and the docked toolbar.
class HomeDock extends StatelessWidget {
  /// The dock row: the composer card's padding around one 44dp control row.
  static const double height =
      2 * FloatingComposerCard.cardPadding + FloatingComposerCard.controlSize;

  /// The dock with the composer card's margins, before any navigation inset.
  static const double layerHeight =
      FloatingComposerCard.topMargin +
      height +
      FloatingComposerCard.bottomMargin;

  final VoidCallback onCompose;
  final VoidCallback onSearch;

  /// Key for the composer field, so a host can name it.
  final Key composeKey;

  const HomeDock({
    required this.onCompose,
    required this.onSearch,
    this.composeKey = kHomeDockComposeKey,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    // Same margins and navigation reserve as the chat's composer card.
    final navigation = FloatingComposerCard.navigationInsetOf(context);
    return SafeArea(
      top: false,
      bottom: false,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          FloatingComposerCard.sideMargin,
          FloatingComposerCard.topMargin,
          FloatingComposerCard.sideMargin,
          navigation + FloatingComposerCard.bottomMargin,
        ),
        child: SizedBox(
          height: height,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Semantics(
                  button: true,
                  label: l10n.ask_hermes,
                  excludeSemantics: true,
                  child: DecoratedBox(
                    decoration: FloatingComposerCard.decorationFor(scheme),
                    child: Material(
                      key: composeKey,
                      type: MaterialType.transparency,
                      borderRadius: const BorderRadius.all(
                        Radius.circular(FloatingComposerCard.cardRadius),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onCompose,
                        child: Padding(
                          padding: const EdgeInsetsDirectional.only(
                            start: 20,
                            end: FloatingComposerCard.cardPadding,
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  l10n.ask_hermes,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: theme.textTheme.bodyLarge?.copyWith(
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                              ),
                              SizedBox.square(
                                dimension: FloatingComposerCard.controlSize,
                                child: Icon(
                                  HermesIcons.mic,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: HermesSpacing.sm),
              SizedBox.square(
                dimension: height,
                child: DecoratedBox(
                  decoration: FloatingComposerCard.decorationFor(
                    scheme,
                    shape: BoxShape.circle,
                  ),
                  child: Material(
                    type: MaterialType.transparency,
                    shape: const CircleBorder(),
                    clipBehavior: Clip.antiAlias,
                    child: IconButton(
                      key: kHomeDockSearchKey,
                      tooltip: l10n.search_chats_and_projects,
                      onPressed: onSearch,
                      icon: Icon(HermesIcons.search, color: scheme.onSurface),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Identifies the sheet's way into the full chat search.
const Key kHomeSearchAllChatsKey = Key('home-search-all-chats');

/// What the Home search sheet hands back: a chat, a project, or a request
/// for the full chat search (message text, AI search) with the typed query.
class HomeSearchResult {
  final Session? session;
  final HermesProject? project;
  final String? fullSearchQuery;

  const HomeSearchResult.session(Session this.session)
    : project = null,
      fullSearchQuery = null;
  const HomeSearchResult.project(HermesProject this.project)
    : session = null,
      fullSearchQuery = null;
  const HomeSearchResult.fullSearch(String this.fullSearchQuery)
    : session = null,
      project = null;
}

/// Search from Home, over the lower part of the screen: a focused field that
/// filters the chats and projects already loaded as the user types.
class HomeSearchSheet extends StatefulWidget {
  final List<Session> sessions;
  final List<HermesProject> projects;

  const HomeSearchSheet({
    required this.sessions,
    required this.projects,
    super.key,
  });

  @override
  State<HomeSearchSheet> createState() => _HomeSearchSheetState();
}

class _HomeSearchSheetState extends State<HomeSearchSheet> {
  final _query = TextEditingController();

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String _title(BuildContext context, Session session) =>
      session.title.trim().isEmpty
      ? context.l10n.untitled_chat
      : session.title.trim();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final media = MediaQuery.of(context);
    final query = _query.text.trim().toLowerCase();
    bool hit(String text) =>
        query.isEmpty || text.toLowerCase().contains(query);
    final chats = widget.sessions
        .where((session) => hit(_title(context, session)))
        .take(30)
        .toList();
    final projects = widget.projects
        .where((project) => hit(project.name))
        .take(10)
        .toList();

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SizedBox(
        height: media.size.height * 0.55,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(
                HermesSpacing.lg,
                0,
                HermesSpacing.lg,
                HermesSpacing.sm,
              ),
              child: SearchBar(
                controller: _query,
                autoFocus: true,
                hintText: l10n.search_chats_and_projects,
                elevation: const WidgetStatePropertyAll(0),
                backgroundColor: WidgetStatePropertyAll(
                  scheme.surfaceContainerHighest,
                ),
                leading: Icon(
                  HermesIcons.search,
                  color: scheme.onSurfaceVariant,
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            ListTile(
              key: kHomeSearchAllChatsKey,
              leading: const Icon(HermesIcons.search),
              title: Text(l10n.search_all_chats),
              trailing: const Icon(HermesIcons.chevronRight),
              onTap: () => Navigator.of(
                context,
              ).pop(HomeSearchResult.fullSearch(_query.text.trim())),
            ),
            Expanded(
              child: chats.isEmpty && projects.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(HermesSpacing.lg),
                      child: Text(
                        l10n.no_chats_or_projects_match,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final project in projects)
                          ListTile(
                            leading: const Icon(HermesIcons.folder),
                            title: Text(
                              project.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.of(
                              context,
                            ).pop(HomeSearchResult.project(project)),
                          ),
                        for (final session in chats)
                          ListTile(
                            leading: const Icon(HermesIcons.chatBubble),
                            title: Text(
                              _title(context, session),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            onTap: () => Navigator.of(
                              context,
                            ).pop(HomeSearchResult.session(session)),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
