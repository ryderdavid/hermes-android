// What a failed legacy `prompt.submit` means for the user's message
// (hmy-mf90). Only a send that never left the phone, or one the gateway
// answered with an error, may be reported as failed. A written send whose
// answer or final event went missing is unconfirmed: the gateway may have
// accepted and even finished it, so the message stays and the chat
// reconciles from server history. Nothing here ever resubmits.
import 'package:uuid/uuid.dart';

import '../services/ws_client.dart';

enum PromptSendOutcome {
  /// Never written, or explicitly refused by the gateway: "Send failed".
  failed,

  /// Written, but no admission answer arrived.
  unconfirmed,

  /// Accepted by the gateway; its final event has not arrived yet.
  acceptedPending,
}

/// Classifies [error] from a submit whose request was [written] (its
/// `onSent` fired) or not.
PromptSendOutcome classifyPromptSendFailure(
  Object error, {
  required bool written,
}) {
  if (!written) return PromptSendOutcome.failed;
  if (error is PromptSubmitOutcomeUnknown) {
    return error.accepted
        ? PromptSendOutcome.acceptedPending
        : PromptSendOutcome.unconfirmed;
  }
  if (error is JsonRpcError) {
    return jsonRpcFailureIsAmbiguous(error)
        ? PromptSendOutcome.unconfirmed
        : PromptSendOutcome.failed;
  }
  // Anything else after the write (a local observer, an I/O error) proves
  // nothing about what the gateway did.
  return PromptSendOutcome.unconfirmed;
}

/// A fresh diagnostic id for one send ([promptSubmitClientSendIdParam]).
String newPromptClientSendId() => const Uuid().v4();
