import 'package:flutter/widgets.dart';

import 'approval_code_view.dart';

/// The code area of an inline approval card (hmy-ksqj.1 × hmy-ksqj.2).
///
/// The card passes the untrimmed command exactly as received here and
/// nowhere else. [ApprovalCodeView] shows it complete: a verified
/// "*Language* formatted" view only when a Python or R script is detected
/// unambiguously and its reflow verifies token for token, otherwise the
/// original only (verbatim, never soft-wrapped, scrolling sideways inside
/// the block). Copy original copies [source] byte for byte. Authorization
/// never depends on what this widget displays: the decision is bound to the
/// gateway request key, not to the shown text.
Widget buildApprovalCodeView({required String source}) =>
    ApprovalCodeView(source: source);
