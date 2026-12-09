import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/theme/code_block_theme.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/code_highlight.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Splits raw markdown into text segments and fenced code blocks.
///
/// Returns a list of [String] (regular markdown, rendered by MarkdownBody)
/// and [MarkdownCodeBlock] (rendered with a copy control). The fenced
/// blocks are removed from the surrounding markdown so they render once,
/// with full fidelity, instead of relying on flutter_markdown's `pre`
/// builder (which leaves its internal inline state unbalanced).
List<Object> splitMarkdownCodeBlocks(String content) {
  final result = <Object>[];
  final regex = RegExp(
    r'```([\w+-]*)[ \t]*\r?\n([\s\S]*?)```',
    multiLine: true,
  );
  var cursor = 0;

  for (final match in regex.allMatches(content)) {
    if (match.start > cursor) {
      result.add(content.substring(cursor, match.start));
    }
    result.add(
      MarkdownCodeBlock(
        code: match.group(2)!,
        language: match.group(1)?.isEmpty ?? true ? null : match.group(1),
      ),
    );
    cursor = match.end;
  }

  if (cursor < content.length) {
    result.add(content.substring(cursor));
  }
  return result;
}

/// Renders a fenced code block: one quiet slab with the fence language in
/// the top-left corner, a copy glyph in the top-right, and syntax colors
/// for languages the app knows. Unknown or unlabeled code renders plain.
///
/// Long lines scroll sideways. Surfaces that show tool output or agent-built
/// blocks opt into a wrap toggle with [wrapToggle].
class MarkdownCodeBlock extends StatefulWidget {
  final String code;
  final String? language;

  /// Whether long lines start wrapped. The reader can switch when
  /// [wrapToggle] is on.
  final bool initialWrap;

  /// Shows a wrap / scroll-sideways toggle next to the copy glyph.
  final bool wrapToggle;

  /// The side of the copy and wrap buttons, in logical pixels.
  final double controlSize;

  const MarkdownCodeBlock({
    super.key,
    required this.code,
    this.language,
    this.initialWrap = false,
    this.wrapToggle = false,
    this.controlSize = 40,
  });

  @override
  State<MarkdownCodeBlock> createState() => _MarkdownCodeBlockState();
}

class _MarkdownCodeBlockState extends State<MarkdownCodeBlock> {
  static const double _inset = HermesSpacing.lg;

  late bool _wrap = widget.initialWrap;
  bool _copied = false;
  Timer? _copiedTimer;

  // Parsed once per source; a theme change only restyles the tokens.
  late String _display;
  List<CodeToken>? _tokens;
  HermesCodeTheme? _spansTheme;
  List<InlineSpan>? _spans;

  @override
  void initState() {
    super.initState();
    _parse();
  }

  @override
  void didUpdateWidget(MarkdownCodeBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code ||
        oldWidget.language != widget.language) {
      _parse();
    }
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  void _parse() {
    _display = _withoutClosingNewline(widget.code);
    _tokens = highlightCode(_display, widget.language);
    _spans = null;
  }

  /// The line break before the closing fence is not part of what is shown;
  /// copy still takes the source exactly.
  static String _withoutClosingNewline(String code) {
    if (code.endsWith('\r\n')) return code.substring(0, code.length - 2);
    if (code.endsWith('\n')) return code.substring(0, code.length - 1);
    return code;
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.code));
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  TextSpan _codeSpan(HermesCodeTheme code, TextStyle base) {
    final tokens = _tokens;
    if (tokens == null) return TextSpan(text: _display, style: base);
    if (_spans == null || !identical(_spansTheme, code)) {
      _spansTheme = code;
      _spans = [
        for (final token in tokens)
          TextSpan(text: token.text, style: code.styleFor(token.scopes)),
      ];
    }
    return TextSpan(style: base, children: _spans);
  }

  Widget _button({
    required String tooltip,
    required IconData icon,
    required VoidCallback onPressed,
    required Color color,
  }) {
    return IconButton(
      tooltip: tooltip,
      icon: Icon(icon, size: 20),
      color: color,
      onPressed: onPressed,
      padding: EdgeInsets.zero,
      constraints: BoxConstraints.tightFor(
        width: widget.controlSize,
        height: widget.controlSize,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final code = HermesCodeTheme.of(context);
    final mono = HermesTokens.of(context).typography.mono.copyWith(
      fontSize: 13,
      height: 1.5,
      letterSpacing: 0,
      color: code.foreground,
    );

    final text = SelectableText.rich(_codeSpan(code, mono));
    final body = _wrap
        ? Padding(
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            child: text,
          )
        : SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: _inset),
            child: text,
          );

    final controls = <Widget>[
      if (widget.wrapToggle)
        _wrap
            ? _button(
                tooltip: l10n.scroll_horizontally,
                icon: HermesIcons.swapHoriz,
                onPressed: () => setState(() => _wrap = false),
                color: code.icon,
              )
            : _button(
                tooltip: l10n.wrap_lines,
                icon: HermesIcons.wrapText,
                onPressed: () => setState(() => _wrap = true),
                color: code.icon,
              ),
      // One node for screen readers: its label flips to the localized
      // confirmation, and it is a live region only while confirming, so
      // Android announces "Code copied" once and stays quiet when the glyph
      // returns. The tap action is re-declared because the button's own
      // semantics are excluded.
      Semantics(
        container: true,
        button: true,
        enabled: true,
        liveRegion: _copied,
        label: _copied ? l10n.code_copied : l10n.copy_code,
        onTap: _copy,
        excludeSemantics: true,
        child: _button(
          tooltip: _copied ? l10n.code_copied : l10n.copy_code,
          icon: _copied ? HermesIcons.check : HermesIcons.copy,
          onPressed: _copy,
          color: code.icon,
        ),
      ),
    ];

    final language = widget.language;
    final Widget content;
    if (language != null || widget.wrapToggle) {
      // The fence language top left, the glyphs top right, code below.
      content = Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(_inset, 4, 4, 0),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    language ?? '',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: code.label,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                ...controls,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: _inset),
            child: body,
          ),
        ],
      );
    } else {
      // No label: the copy glyph sits beside the first line, in its own
      // column so a long line never scrolls underneath it.
      content = Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: _inset),
              child: body,
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 4, right: 4),
            child: Row(mainAxisSize: MainAxisSize.min, children: controls),
          ),
        ],
      );
    }

    return Container(
      key: const Key('markdown-code-block'),
      margin: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: code.background,
        borderRadius: BorderRadius.circular(HermesRadius.lgPlus),
        border: Border.all(color: code.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}
