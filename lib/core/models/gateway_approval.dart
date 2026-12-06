import '../services/thread_wire.dart';

enum GatewayApprovalChoice {
  once('once'),
  session('session'),
  always('always'),
  deny('deny');

  final String wireValue;

  const GatewayApprovalChoice(this.wireValue);

  static GatewayApprovalChoice? fromWireValue(String value) {
    for (final choice in values) {
      if (choice.wireValue == value) return choice;
    }
    return null;
  }
}

/// A command approval emitted by the Hermes Desktop gateway.
///
/// The backend is authoritative about the available scopes. Android also
/// removes unsafe combinations defensively so a malformed event cannot expose
/// a permanent approval when Hermes says it is unavailable.
class GatewayApprovalRequest {
  /// The command exactly as Hermes sent it: untrimmed, already redacted by
  /// the gateway. Copy and authorization refer to this text, never to a
  /// formatted view of it.
  final String command;

  /// The gateway's description, as received (untrimmed).
  final String description;
  final bool allowPermanent;
  final bool smartDenied;
  final List<GatewayApprovalChoice> choices;

  /// The client-side key of the peer-to-peer server request that carried
  /// this approval (`server_request_id`), or `null` on the legacy
  /// session-keyed path, which carries no identity.
  final String? serverRequestId;

  /// The gateway's own approval id (`request_id`), stable across replays and
  /// reconnects; `null` when the gateway sent none.
  final String? gatewayRequestId;

  /// The tool that asked (`tool_name`), when the gateway named it.
  final String? toolName;

  /// The thread that raised this approval, when a thread did. `null` for the
  /// main agent's own approvals.
  final ThreadApprovalAttribution? thread;

  /// The gateway runs this approval card-only (`approvals.card_only`): only
  /// an explicit tap on this exact card (once or deny) answers it. No
  /// notification action, slash command, text reply or blanket answer can.
  final bool cardOnly;

  /// When the gateway stops waiting (`expires_at`), if it said.
  final DateTime? expiresAt;

  const GatewayApprovalRequest({
    required this.command,
    required this.description,
    required this.allowPermanent,
    required this.smartDenied,
    required this.choices,
    this.serverRequestId,
    this.gatewayRequestId,
    this.toolName,
    this.thread,
    this.cardOnly = false,
    this.expiresAt,
  });

  factory GatewayApprovalRequest.fromEventData(Map<String, dynamic> data) {
    final smartDenied = data['smart_denied'] == true;
    final allowPermanent = data['allow_permanent'] != false && !smartDenied;
    final rawChoices = data['choices'];
    final parsedChoices = <GatewayApprovalChoice>[];

    if (rawChoices is List) {
      for (final rawChoice in rawChoices) {
        final choice = GatewayApprovalChoice.fromWireValue(
          rawChoice.toString(),
        );
        if (choice != null && !parsedChoices.contains(choice)) {
          parsedChoices.add(choice);
        }
      }
    }

    final choices = parsedChoices.isEmpty
        ? smartDenied
              ? <GatewayApprovalChoice>[
                  GatewayApprovalChoice.once,
                  GatewayApprovalChoice.deny,
                ]
              : allowPermanent
              ? <GatewayApprovalChoice>[
                  GatewayApprovalChoice.once,
                  GatewayApprovalChoice.session,
                  GatewayApprovalChoice.always,
                  GatewayApprovalChoice.deny,
                ]
              : <GatewayApprovalChoice>[
                  GatewayApprovalChoice.once,
                  GatewayApprovalChoice.session,
                  GatewayApprovalChoice.deny,
                ]
        : parsedChoices.where((choice) {
            if (smartDenied) {
              return choice == GatewayApprovalChoice.once ||
                  choice == GatewayApprovalChoice.deny;
            }
            if (!allowPermanent && choice == GatewayApprovalChoice.always) {
              return false;
            }
            return true;
          }).toList();

    if (!choices.contains(GatewayApprovalChoice.deny)) {
      choices.add(GatewayApprovalChoice.deny);
    }
    final cardOnly = data['card_only'] == true;
    if (cardOnly) {
      // A card-only request is one exact decision: never a standing grant.
      choices.removeWhere(
        (choice) =>
            choice != GatewayApprovalChoice.once &&
            choice != GatewayApprovalChoice.deny,
      );
    }
    final rawExpiry = data['expires_at'];
    final expiresAt = rawExpiry is num && rawExpiry > 0
        ? DateTime.fromMillisecondsSinceEpoch(
            (rawExpiry * 1000).round(),
            isUtc: true,
          )
        : null;

    return GatewayApprovalRequest(
      // Kept exactly as received: "Copy original" must reproduce the
      // gateway's text byte for byte, leading and trailing whitespace too.
      command: data['command']?.toString() ?? '',
      description:
          data['description']?.toString() ?? 'Hermes wants to run a command.',
      allowPermanent: allowPermanent && !cardOnly,
      smartDenied: smartDenied,
      choices: List.unmodifiable(choices),
      serverRequestId: _identity(data['server_request_id']),
      gatewayRequestId: _identity(data['request_id']),
      toolName: _identity(data['tool_name']),
      thread: ThreadApprovalAttribution.parse(data),
      cardOnly: cardOnly,
      expiresAt: expiresAt,
    );
  }

  /// A non-empty identity string, or `null`. Identities are compared, never
  /// shown, so surrounding whitespace is not part of them.
  static String? _identity(Object? raw) {
    final value = raw?.toString().trim();
    return value == null || value.isEmpty ? null : value;
  }
}
