/// A request-ID keyed clarification prompt emitted by Hermes.
///
/// Stock Hermes gateways emit clarification prompts in two wire shapes:
///
/// * Flat (single question, legacy):
///   `{"request_id": ..., "question": ..., "choices": [...], "multi_select": ...}`
/// * Batch (current Hermes agent builds, even for a single question):
///   `{"request_id": ..., "questions": [{"qid": ..., "question": ..., "choices": [...], "multi_select": ...}]}`
///
/// Batch responses must echo the per-question `qid` back as `question_id` so
/// the gateway can lock each answer independently.
class GatewayClarifyRequest {
  final String requestId;

  /// The per-question id inside a batch `questions[]` payload. Null for the
  /// flat single-question shape.
  final String? questionId;
  final String question;
  final List<String> choices;
  final bool multiSelect;

  /// The choice Hermes suggests, when it marks one (hmy-v3iy): a
  /// `recommended` field (the index or the choice text), or a choice ending
  /// in "(Recommended)", which is shown without that suffix.
  final int? recommendedIndex;

  const GatewayClarifyRequest({
    required this.requestId,
    required this.question,
    required this.choices,
    required this.multiSelect,
    this.questionId,
    this.recommendedIndex,
  });

  bool get hasChoices => choices.isNotEmpty;

  /// Parses a `clarify.request` event payload into zero or more prompts.
  ///
  /// Batch payloads expand to one prompt per question (each carrying its own
  /// `questionId`); flat payloads expand to a single prompt with no
  /// `questionId`. Questions missing a usable `qid` in a batch are dropped,
  /// since the gateway cannot correlate an answer without one.
  static List<GatewayClarifyRequest> fromEventDataList(
    Map<String, dynamic> data,
  ) {
    final requestId = data['request_id']?.toString().trim() ?? '';
    if (requestId.isEmpty) return const [];

    final rawQuestions = data['questions'];
    if (rawQuestions is List) {
      final requests = <GatewayClarifyRequest>[];
      for (final rawQuestion in rawQuestions) {
        if (rawQuestion is! Map) continue;
        final qid = rawQuestion['qid']?.toString().trim() ?? '';
        if (qid.isEmpty) continue;
        final (choices, recommended) = _choicesWithRecommendation(
          rawQuestion['choices'],
          rawQuestion['recommended'],
        );
        requests.add(
          GatewayClarifyRequest(
            requestId: requestId,
            questionId: qid,
            question: _normalizeQuestion(rawQuestion['question']?.toString()),
            choices: choices,
            multiSelect:
                rawQuestion['multi_select'] == true && choices.isNotEmpty,
            recommendedIndex: recommended,
          ),
        );
      }
      return requests;
    }

    final flat = fromEventData(data);
    return flat == null ? const [] : [flat];
  }

  /// Parses the legacy flat single-question payload.
  static GatewayClarifyRequest? fromEventData(Map<String, dynamic> data) {
    final requestId = data['request_id']?.toString().trim() ?? '';
    if (requestId.isEmpty) return null;

    final (choices, recommended) = _choicesWithRecommendation(
      data['choices'],
      data['recommended'],
    );
    final question = _normalizeQuestion(data['question']?.toString());

    return GatewayClarifyRequest(
      requestId: requestId,
      question: question.isEmpty
          ? 'Hermes needs more information to continue.'
          : question,
      choices: choices,
      multiSelect: data['multi_select'] == true && choices.isNotEmpty,
      recommendedIndex: recommended,
    );
  }

  static final _recommendedSuffix = RegExp(
    r'\s*[(\[]\s*recommended\s*[)\]]\s*$',
    caseSensitive: false,
  );

  /// The usable choices, and which one Hermes recommends, if any.
  static (List<String>, int?) _choicesWithRecommendation(
    Object? rawChoices,
    Object? rawRecommended,
  ) {
    final raw = _normalizeChoices(rawChoices);
    int? recommended;
    final choices = <String>[];
    for (final (index, choice) in raw.indexed) {
      final stripped = choice.replaceFirst(_recommendedSuffix, '');
      if (stripped != choice && stripped.trim().isNotEmpty) {
        recommended ??= index;
        choices.add(stripped);
      } else {
        choices.add(choice);
      }
    }
    if (rawRecommended is int &&
        rawRecommended >= 0 &&
        rawRecommended < choices.length) {
      recommended = rawRecommended;
    } else if (rawRecommended is String && rawRecommended.trim().isNotEmpty) {
      final at = choices.indexOf(rawRecommended.trim());
      if (at >= 0) recommended = at;
    }
    return (List<String>.unmodifiable(choices), recommended);
  }

  static List<String> _normalizeChoices(Object? rawChoices) {
    if (rawChoices is! List) return const <String>[];
    return rawChoices
        .whereType<String>()
        .where(
          (choice) =>
              choice.trim().isNotEmpty &&
              choice.length <= 200 &&
              !choice.contains('\n') &&
              !choice.contains('\r'),
        )
        .toList(growable: false);
  }

  static String _normalizeQuestion(String? rawQuestion) =>
      rawQuestion?.trim() ?? '';

  /// Identity key for queue de-duplication: two prompts are the same prompt
  /// only when both the gateway request id and the per-question id agree.
  String get identityKey =>
      questionId == null ? requestId : '$requestId::$questionId';
}
