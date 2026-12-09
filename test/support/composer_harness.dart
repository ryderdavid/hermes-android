import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hermes_android/core/controllers/voice_composer_controller.dart';
import 'package:hermes_android/core/models/attachment_draft.dart';
import 'package:hermes_android/core/utils/reply_quote.dart';
import 'package:hermes_android/core/widgets/chat_composer.dart';
import 'package:hermes_android/core/widgets/floating_composer.dart';

import 'fake_voice_composer_adapter.dart';

/// Records what a [ChatComposer] asked its host to do, and lets a test drive
/// its state the way ChatScreen would.
class ComposerHost {
  ComposerHost({String text = '', this.attachments = const [], this.replyQuote})
    : textController = TextEditingController(text: text) {
    voiceComposer = VoiceComposerController(
      textController: textController,
      adapter: FakeVoiceComposerAdapter(),
    );
  }

  final TextEditingController textController;
  late final VoiceComposerController voiceComposer;
  List<AttachmentDraft> attachments;

  /// The reply quoted above the draft; null shows none.
  ReplyQuote? replyQuote;
  int quoteRemovals = 0;

  bool streaming = false;
  int sends = 0;
  int stops = 0;
  int modelTaps = 0;

  /// What ChatScreen would pass as the transcript + composer height.
  double availableHeight = 600;

  /// Model pill text; null hides the pill (as in most fixtures).
  String? modelLabel;
  String? effortLabel;

  ChatComposer build({double? availableHeight}) => ChatComposer(
    availableHeight: availableHeight ?? this.availableHeight,
    textController: textController,
    textEnabled: true,
    attachments: attachments,
    attachmentsBusy: false,
    onMoveAttachment: (_, _) {},
    onRetryAttachment: (_) {},
    onRemoveAttachment: (_) {},
    voiceComposer: voiceComposer,
    onStartVoice: streaming ? null : () {},
    onAttach: streaming ? null : () {},
    streaming: streaming,
    onSend: () => sends++,
    onStop: () => stops++,
    modelLabel: modelLabel,
    effortLabel: effortLabel,
    onModelTap: streaming ? null : () => modelTaps++,
    replyQuote: replyQuote,
    onRemoveReplyQuote: () => quoteRemovals++,
  );

  /// An image draft that has finished uploading.
  static AttachmentDraft photo(int index) => AttachmentDraft(
    id: 'photo-$index',
    cachedPath: '/fixture/photo-$index.png',
    name: 'photo-$index.png',
    byteLength: 2048,
    mediaType: 'image/png',
    kind: AttachmentDraftKind.image,
    sanitized: true,
    status: AttachmentDraftStatus.attached,
  );
}

/// Hosts the composer at the bottom of a scaffold, rebuilding through
/// [StatefulBuilder] so a test can flip host state with `setState`.
class ComposerScaffold extends StatefulWidget {
  const ComposerScaffold({required this.host, super.key});

  final ComposerHost host;

  @override
  State<ComposerScaffold> createState() => ComposerScaffoldState();
}

class ComposerScaffoldState extends State<ComposerScaffold> {
  void update(VoidCallback change) => setState(change);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: Column(
        children: [
          const Expanded(child: SizedBox.shrink()),
          widget.host.build(),
        ],
      ),
    );
  }
}

/// Taps the folded composer's field, as a user does, so it shows the
/// expanded layout: the composer folds to one row while the field does not
/// have focus (chat-review-and-compose D7).
Future<void> expandComposer(WidgetTester tester) async {
  expect(find.byKey(ComposerTextField.foldedPreviewKey), findsOneWidget);
  await tester.tap(
    find.descendant(
      of: find.byType(ComposerTextField),
      matching: find.byType(TextField),
    ),
  );
  await tester.pump();
}
