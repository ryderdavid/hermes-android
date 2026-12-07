import 'package:flutter/material.dart';
import '../l10n/l10n.dart';
import '../services/mcp_phone_oauth.dart';

/// Leaving the dialog cancels even if the browser or gateway hasn't answered.
class McpSignInDialog extends StatefulWidget {
  const McpSignInDialog({required this.createAttempt, super.key});
  final McpPhoneOAuth Function() createAttempt;
  @override
  State<McpSignInDialog> createState() => _McpSignInDialogState();
}

class _McpSignInDialogState extends State<McpSignInDialog> {
  final name = TextEditingController();
  McpPhoneOAuth? attempt;
  McpSignInResult? result;

  @override
  void dispose() {
    attempt?.cancel();
    name.dispose();
    super.dispose();
  }

  Future<void> _start() async {
    if (attempt != null || name.text.trim().isEmpty) return;
    final flow = widget.createAttempt();
    setState(() {
      attempt = flow;
      result = null;
    });
    final outcome = await flow.run(name.text);
    if (mounted) {
      setState(() {
        result = outcome;
        attempt = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l10n;
    final message = switch (result) {
      McpSignInResult.approved => l.mcpSignInApproved,
      McpSignInResult.cancelled => l.mcpSignInCancelled,
      McpSignInResult.expired => l.mcpSignInExpired,
      McpSignInResult.disconnected => l.mcpSignInDisconnected,
      McpSignInResult.unsupported => l.mcpSignInUnsupported,
      McpSignInResult.browserFailed => l.mcpSignInBrowserFailed,
      McpSignInResult.failed => l.mcpSignInFailed,
      null => attempt == null ? l.mcpSignInHint : l.mcpSignInWaiting,
    };
    return AlertDialog(
      scrollable: true,
      title: Text(l.mcpSignIn),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: name,
            enabled: attempt == null && result != McpSignInResult.approved,
            autocorrect: false,
            enableSuggestions: false,
            decoration: InputDecoration(labelText: l.mcpServerName),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 12),
          Text(message),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            attempt?.cancel();
            Navigator.pop(context);
          },
          child: Text(attempt == null ? l.close : l.cancel),
        ),
        if (attempt == null && result != McpSignInResult.approved)
          FilledButton(
            onPressed: name.text.trim().isEmpty ? null : _start,
            child: Text(l.mcpSignIn),
          ),
      ],
    );
  }
}
