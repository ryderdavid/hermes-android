import 'package:hermes_android/core/surfaces/surface_wire.dart';

import 'a2ui_payloads.dart';
import 'catalog_payloads.dart';

/// The gateway's Sequence fixture: 3 actors and 6 messages, with a `self`
/// loop, two replies and an `async` message (and frames).
SurfaceEnvelope handshakeSequenceSurface() =>
    gatewayRender('valid_sequence_v1_1');

/// A `Sequence` component with [actors] (`a0`, `a1`, ...) and [messages] as
/// `(from, to, label, kind)`.
Map<String, dynamic> sequenceComponent(
  String id,
  List<String> actors,
  List<(String, String, String, String?)> messages, {
  String summary = 'A sequence.',
  List<Map<String, dynamic>>? frames,
}) => {
  'id': id,
  'component': 'Sequence',
  'actors': [
    for (final (index, label) in actors.indexed)
      {'id': 'a$index', 'label': label},
  ],
  'messages': [
    for (final (from, to, label, kind) in messages)
      {'from': from, 'to': to, 'label': label, 'kind': ?kind},
  ],
  'summary': summary,
  'frames': ?frames,
};

/// Six actors, so a phone shows four columns and a hint. Messages reach the
/// hidden actors, run between them, and loop on one of them.
SurfaceEnvelope wideSequenceSurface() =>
    honestSurface('s_seq_wide', 'Checkout', [
      a2uiCard('root', 'seq'),
      sequenceComponent(
        'seq',
        ['App', 'API', 'Cart', 'Payments', 'Bank', 'Mailer'],
        [
          ('a0', 'a1', 'checkout', null),
          ('a1', 'a2', 'load cart', null),
          ('a2', 'a1', 'items', 'reply'),
          ('a1', 'a3', 'charge', null),
          ('a3', 'a4', 'authorise', null),
          ('a4', 'a4', 'fraud check', 'self'),
          ('a4', 'a3', 'approved', 'reply'),
          ('a4', 'a5', 'notify', 'async'),
          ('a1', 'a5', 'send receipt', 'async'),
          ('a1', 'a0', 'done', 'reply'),
        ],
        summary:
            'The app checks out through the API, which loads the cart and '
            'charges the card; the bank approves and the mailer sends a '
            'receipt.',
      ),
    ]);

/// Two actors and a label too long for two lines in one column.
SurfaceEnvelope longLabelSequenceSurface() =>
    honestSurface('s_seq_long', 'Retry', [
      a2uiCard('root', 'seq'),
      sequenceComponent(
        'seq',
        ['Worker', 'Queue'],
        [
          ('a0', 'a1', 'take the next job', null),
          (
            'a1',
            'a0',
            'a job that has already failed twice, with its last error and '
                'the time it may run again, so the worker can back off',
            'reply',
          ),
        ],
        summary: 'A worker takes a job; the queue hands back a retried one.',
      ),
    ]);
