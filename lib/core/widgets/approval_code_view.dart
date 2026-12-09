import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

import 'package:hermes_android/core/l10n/l10n.dart';
import 'package:hermes_android/core/theme/code_block_theme.dart';
import 'package:hermes_android/core/theme/hermes_theme.dart';
import 'package:hermes_android/core/utils/approval_code_detect.dart';
import 'package:hermes_android/core/utils/approval_code_reflow.dart';
import 'package:hermes_android/core/utils/code_highlight.dart';

/// The code part of an approval card: the complete command, a verified
/// formatted view when one exists, and Copy original.
///
/// - [source] is kept exactly as received. Copy original copies it byte for
///   byte, whichever view is showing; the formatted view is never presented
///   as the text being authorized.
/// - The Original view shows [source] at the regular code size without soft
///   wrap; long lines scroll sideways inside the code block only, so the card
///   and the transcript never scroll sideways.
/// - A "*Language* formatted" view is offered only when a Python or R script
///   is found in an unambiguous form and the reflow verifies token for token
///   (see `reflowApprovalScript`). Otherwise only the original is shown.
/// - Highlighting is local and display-only; over the highlight size limit
///   the code shows plain but complete. Nothing is ever executed.
class ApprovalCodeView extends StatefulWidget {
  const ApprovalCodeView({super.key, required this.source, this.languageHint});

  /// The command exactly as the gateway sent it, untrimmed.
  final String source;

  /// The tool name or the gateway's language hint, when present. Only
  /// `python` and `r` (and their aliases) make the whole command a script.
  final String? languageHint;

  @override
  State<ApprovalCodeView> createState() => _ApprovalCodeViewState();
}

class _ApprovalCodeViewState extends State<ApprovalCodeView> {
  static const double _inset = HermesSpacing.md;
  static const double _fontSize = 13;
  static const double _lineHeight = 1.5;

  ApprovalScript? _script;
  bool _showOriginal = false;
  bool _copied = false;
  Timer? _copiedTimer;

  // Reflow results by column count; null means "not verified".
  final Map<int, String?> _formattedByColumns = {};
  List<InlineSpan>? _originalSpans;
  HermesCodeTheme? _originalTheme;
  final Map<String, List<InlineSpan>> _formattedSpans = {};
  HermesCodeTheme? _formattedTheme;

  @override
  void initState() {
    super.initState();
    _analyse();
  }

  @override
  void didUpdateWidget(ApprovalCodeView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.source != widget.source ||
        oldWidget.languageHint != widget.languageHint) {
      _analyse();
    }
  }

  @override
  void dispose() {
    _copiedTimer?.cancel();
    super.dispose();
  }

  void _analyse() {
    final source = widget.source;
    _script = source.length > kCodeHighlightMaxChars
        ? null
        : detectApprovalScript(source, languageHint: widget.languageHint);
    _formattedByColumns.clear();
    _formattedSpans.clear();
    _originalSpans = null;
  }

  String? _formattedFor(int columns) {
    final script = _script;
    if (script == null) return null;
    return _formattedByColumns.putIfAbsent(columns, () {
      final body = reflowApprovalScript(
        script.body,
        script.language,
        width: columns,
      );
      return body == null ? null : '${script.prefix}$body${script.suffix}';
    });
  }

  Future<void> _copy() async {
    await Clipboard.setData(ClipboardData(text: widget.source));
    if (!mounted) return;
    setState(() => _copied = true);
    _copiedTimer?.cancel();
    _copiedTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _copied = false);
    });
  }

  static String _languageName(ApprovalScriptLanguage? language) =>
      switch (language) {
        ApprovalScriptLanguage.python => 'Python',
        ApprovalScriptLanguage.r => 'R',
        null => 'Shell',
      };

  static String _grammar(ApprovalScriptLanguage language) =>
      language == ApprovalScriptLanguage.python ? 'python' : 'r';

  /// Highlighted spans: the shell wrapper as bash, the script in its own
  /// language. Plain text when over the limit or a grammar declines.
  List<InlineSpan> _spans(
    HermesCodeTheme code,
    String prefix,
    String body,
    String suffix,
    String? bodyGrammar,
  ) {
    final whole = '$prefix$body$suffix';
    if (whole.length > kCodeHighlightMaxChars) return [TextSpan(text: whole)];
    List<InlineSpan> part(String text, String? grammar) {
      if (text.isEmpty) return const [];
      final tokens = highlightCode(text, grammar);
      if (tokens == null) return [TextSpan(text: text)];
      return [
        for (final token in tokens)
          TextSpan(text: token.text, style: code.styleFor(token.scopes)),
      ];
    }

    return [
      ...part(prefix, 'bash'),
      ...part(body, bodyGrammar),
      ...part(suffix, 'bash'),
    ];
  }

  List<InlineSpan> _originalSpansFor(HermesCodeTheme code) {
    if (_originalSpans != null && identical(_originalTheme, code)) {
      return _originalSpans!;
    }
    _originalTheme = code;
    final script = _script;
    return _originalSpans = script == null
        ? _spans(code, '', widget.source, '', 'bash')
        : _spans(
            code,
            script.prefix,
            script.body,
            script.suffix,
            _grammar(script.language),
          );
  }

  List<InlineSpan> _formattedSpansFor(HermesCodeTheme code, String formatted) {
    if (!identical(_formattedTheme, code)) {
      _formattedTheme = code;
      _formattedSpans.clear();
    }
    final script = _script!;
    return _formattedSpans.putIfAbsent(formatted, () {
      final body = formatted.substring(
        script.prefix.length,
        formatted.length - script.suffix.length,
      );
      return _spans(
        code,
        script.prefix,
        body,
        script.suffix,
        _grammar(script.language),
      );
    });
  }

  /// How many monospace columns fit in [width].
  int _columnsFor(double width, TextStyle mono) {
    final painter = TextPainter(
      text: TextSpan(text: '0000000000', style: mono),
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    )..layout();
    final charWidth = painter.width / 10;
    painter.dispose();
    if (charWidth <= 0 || !width.isFinite) return 80;
    return (width / charWidth).floor().clamp(24, 160);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final code = HermesCodeTheme.of(context);
    final mono = HermesTokens.of(context).typography.mono.copyWith(
      fontSize: _fontSize,
      height: _lineHeight,
      letterSpacing: 0,
      color: code.foreground,
    );
    final script = _script;
    final languageName = _languageName(script?.language);

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = _columnsFor(constraints.maxWidth - 2 * _inset, mono);
        final formatted = _formattedFor(columns);
        final showFormatted = formatted != null && !_showOriginal;

        final Widget text = showFormatted
            ? Text.rich(
                TextSpan(
                  style: mono,
                  children: _formattedSpansFor(code, formatted),
                ),
                key: const Key('approval-code-formatted'),
                softWrap: false,
              )
            : SelectableText.rich(
                TextSpan(style: mono, children: _originalSpansFor(code)),
                key: const Key('approval-code-original'),
              );

        final copyLabel = _copied
            ? l10n.approval_code_copied
            : l10n.approval_code_copy_original;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (formatted != null)
              Padding(
                padding: const EdgeInsets.only(bottom: HermesSpacing.sm),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Semantics(
                    container: true,
                    label: l10n.approval_code_layout,
                    child: SegmentedButton<bool>(
                      key: const Key('approval-code-mode'),
                      showSelectedIcon: false,
                      style: const ButtonStyle(
                        tapTargetSize: MaterialTapTargetSize.padded,
                      ),
                      segments: [
                        ButtonSegment<bool>(
                          value: false,
                          label: Text(
                            l10n.approval_code_formatted(languageName),
                            key: const Key('approval-code-mode-formatted'),
                          ),
                        ),
                        ButtonSegment<bool>(
                          value: true,
                          label: Text(
                            l10n.approval_code_original,
                            key: const Key('approval-code-mode-original'),
                          ),
                        ),
                      ],
                      selected: {_showOriginal},
                      onSelectionChanged: (selection) =>
                          setState(() => _showOriginal = selection.first),
                    ),
                  ),
                ),
              ),
            Container(
              key: const Key('approval-code-block'),
              decoration: BoxDecoration(
                color: code.background,
                borderRadius: BorderRadius.circular(HermesRadius.md),
                border: Border.all(color: code.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      _inset,
                      0,
                      HermesSpacing.xs,
                      0,
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            languageName,
                            key: const Key('approval-code-language'),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: code.label,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Semantics(
                          container: true,
                          liveRegion: _copied,
                          child: TextButton(
                            key: const Key('approval-code-copy'),
                            onPressed: _copy,
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              tapTargetSize: MaterialTapTargetSize.padded,
                            ),
                            child: Text(copyLabel),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SingleChildScrollView(
                    key: const Key('approval-code-scroll'),
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.fromLTRB(
                      _inset,
                      0,
                      _inset,
                      _inset,
                    ),
                    child: text,
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}
