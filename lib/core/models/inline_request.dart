import 'gateway_clarify.dart';
import 'gateway_sensitive_prompt.dart';

/// What a question or secret card shows (hmy-v3iy).
enum InlineRequestPhase {
  /// Waiting on the owner; the card's controls are live.
  live,

  /// The owner's answer is on its way to the gateway.
  sending,

  /// The gateway took the owner's answer.
  answered,

  /// The owner skipped the request (the gateway's empty answer).
  skipped,

  /// The gateway withdrew the request, or it was resolved elsewhere, before
  /// the owner answered here.
  closed,
}

/// A clarify question or a secret prompt drawn inline in the transcript, in
/// place of the modal dialog it used to open.
///
/// A secret entry never holds the secret: the value lives only in the card's
/// text field until it is sent, and nothing about it is recorded here.
class InlineRequestEntry {
  InlineRequestEntry.clarify(
    GatewayClarifyRequest request, {
    required this.responseGeneration,
    required this.createdAt,
    this.anchorMessageId,
  }) : key = clarifyKey(request.identityKey),
       clarify = request,
       secret = null;

  InlineRequestEntry.secret(
    GatewaySensitivePromptRequest request, {
    required this.responseGeneration,
    required this.createdAt,
    this.anchorMessageId,
  }) : key = secretKey(request.requestId),
       clarify = null,
       secret = request;

  /// Prefixes keep these keys apart from approval request ids, which share
  /// the transcript's card placement (`ChatApprovalAnchor`).
  static const clarifyPrefix = 'ask:';
  static const secretPrefix = 'secret:';

  static String clarifyKey(String identityKey) => '$clarifyPrefix$identityKey';
  static String secretKey(String requestId) => '$secretPrefix$requestId';

  static bool isInlineKey(String key) =>
      key.startsWith(clarifyPrefix) || key.startsWith(secretPrefix);

  final String key;
  final GatewayClarifyRequest? clarify;
  final GatewaySensitivePromptRequest? secret;
  final int responseGeneration;
  final DateTime createdAt;

  /// The tool call (or stored row) that was newest when the request
  /// arrived; the card goes directly below it.
  final String? anchorMessageId;

  InlineRequestPhase phase = InlineRequestPhase.live;

  /// The clarify answer the owner sent, shown in the settled chip. Always
  /// `null` for a secret.
  String? answer;
  DateTime? decidedAt;

  /// Why the last send failed, shown inside the card.
  String? error;

  bool get isClarify => clarify != null;

  /// Whether the owner can still answer from the card.
  bool get live => phase == InlineRequestPhase.live;

  /// Whether the request still waits on the owner (live or sending).
  bool get waiting =>
      phase == InlineRequestPhase.live || phase == InlineRequestPhase.sending;

  /// What the notice may say about the request: the question, or the
  /// secret's name. Never a value.
  String get detail => clarify?.question ?? secret!.title;
}
