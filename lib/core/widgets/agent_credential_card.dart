import 'dart:async';

import 'package:flutter/material.dart';

import '../services/agent_credential_service.dart';
import '../services/biometric_gate.dart';
import '../services/connection_manager.dart' show SavedConnection;
import '../expressive/expressive.dart';
import 'package:hermes_android/core/l10n/l10n.dart';

/// Settings card for the stored agent SUDO password: save, enable automatic
/// answers, review the audit trail, or clear. The password itself is never
/// displayed, logged, or copied into state that outlives the save form.
///
/// Saving and clearing happen inside the card (hmy-v3iy): the password
/// fields open in place with Not now and Save, and Clear asks for its
/// confirmation in place too. Neither opens a dialog.
class AgentCredentialCard extends StatefulWidget {
  const AgentCredentialCard({
    required this.connection,
    super.key,
    this.serviceFactory,
    this.gateFactory,
  });

  final SavedConnection connection;

  /// Test hooks: how to build the credential service and the biometric gate.
  final Future<AgentCredentialService> Function()? serviceFactory;
  final BiometricGate Function()? gateFactory;

  @override
  State<AgentCredentialCard> createState() => _AgentCredentialCardState();
}

/// What the card shows below its rows.
enum _CredentialForm { none, save, clearConfirm }

class _AgentCredentialCardState extends State<AgentCredentialCard> {
  static const passwordKey = Key('agent-sudo-password');
  static const confirmKey = Key('agent-sudo-password-confirm');
  static const notNowKey = Key('agent-sudo-not-now');
  static const saveKey = Key('agent-sudo-save');
  static const clearConfirmKey = Key('agent-sudo-clear-confirm');
  static const clearCancelKey = Key('agent-sudo-clear-cancel');

  final TextEditingController _first = TextEditingController();
  final TextEditingController _second = TextEditingController();
  _CredentialForm _form = _CredentialForm.none;
  String _errorKey = '';
  bool _saving = false;

  /// Completes when the open save form closes: `true` once saved.
  Completer<bool>? _saveDone;

  AgentCredentialService? _service;
  bool _saved = false;
  bool _autoAnswer = false;
  bool _fetch = false;
  List<AgentSudoAuditEntry> _audit = const [];

  String get _connectionIdentity =>
      '${widget.connection.baseUrl}|'
      '${widget.connection.gatewayPrefix ?? ''}|'
      '${widget.connection.desktopGatewayUrl ?? ''}';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _first.clear();
    _second.clear();
    _first.dispose();
    _second.dispose();
    final done = _saveDone;
    if (done != null && !done.isCompleted) done.complete(false);
    super.dispose();
  }

  Future<void> _load() async {
    final service =
        await (widget.serviceFactory ?? AgentCredentialService.open)();
    if (!mounted) return;
    final saved = await service.hasSudoPassword(_connectionIdentity);
    if (!mounted) return;
    setState(() {
      _service = service;
      _saved = saved;
      _autoAnswer = service.isAutoAnswerEnabled(_connectionIdentity);
      _fetch = service.isFetchEnabled(_connectionIdentity);
      _audit = service.auditEntries();
    });
  }

  Future<void> _refresh() async {
    final service = _service;
    if (service == null) return;
    final saved = await service.hasSudoPassword(_connectionIdentity);
    if (!mounted) return;
    setState(() {
      _saved = saved;
      _autoAnswer = service.isAutoAnswerEnabled(_connectionIdentity);
      _fetch = service.isFetchEnabled(_connectionIdentity);
      _audit = service.auditEntries();
    });
  }

  Future<void> _onAutoAnswerChanged(bool value) async {
    final service = _service;
    if (service == null) return;
    final l10n = context.l10n;
    final biometricReason = l10n.agent_sudo_biometric_reason;
    if (!value) {
      await service.setAutoAnswerEnabled(_connectionIdentity, false);
      await _refresh();
      return;
    }
    if (!_saved) {
      // Nothing stored yet: saving below is the gate.
      final saved = await _openSaveForm();
      if (!saved) {
        _showEnableCancelled(l10n.agent_sudo_enable_needs_password);
        return;
      }
    }
    final gate = (widget.gateFactory ?? BiometricGate.new)();
    final outcome = await gate.authenticateDetailed(
      localizedReason: biometricReason,
    );
    if (outcome.result == BiometricGateResult.authenticated) {
      // Gate passed; enable below.
    } else if (outcome.result == BiometricGateResult.cancelled) {
      _showEnableCancelled(l10n.agent_sudo_enable_cancelled);
      await _refresh();
      return;
    } else {
      // No biometric/PIN, or a platform error: say why, then fall back to
      // re-entering the SUDO password as the gate.
      _showEnableCancelled(
        l10n.agent_sudo_enable_biometric_error(outcome.errorCode ?? 'unknown'),
      );
      final saved = await _openSaveForm();
      if (!saved) {
        _showEnableCancelled(l10n.agent_sudo_enable_needs_password);
        return;
      }
    }
    await service.setAutoAnswerEnabled(_connectionIdentity, true);
    await _refresh();
  }

  Future<void> _onFetchChanged(bool value) async {
    final service = _service;
    if (service == null) return;
    final l10n = context.l10n;
    final biometricReason = l10n.agent_sudo_biometric_reason;
    if (!value) {
      await service.setFetchEnabled(_connectionIdentity, false);
      await _refresh();
      return;
    }
    if (!_saved) {
      final saved = await _openSaveForm();
      if (!saved) {
        _showEnableCancelled(l10n.agent_sudo_enable_needs_password);
        return;
      }
    }
    final gate = (widget.gateFactory ?? BiometricGate.new)();
    final outcome = await gate.authenticateDetailed(
      localizedReason: biometricReason,
    );
    if (outcome.result == BiometricGateResult.authenticated) {
      // Gate passed; enable below.
    } else if (outcome.result == BiometricGateResult.cancelled) {
      _showEnableCancelled(l10n.agent_sudo_enable_cancelled);
      await _refresh();
      return;
    } else {
      _showEnableCancelled(
        l10n.agent_sudo_enable_biometric_error(outcome.errorCode ?? 'unknown'),
      );
      final saved = await _openSaveForm();
      if (!saved) {
        _showEnableCancelled(l10n.agent_sudo_enable_needs_password);
        return;
      }
    }
    await service.setFetchEnabled(_connectionIdentity, true);
    await _refresh();
  }

  void _showEnableCancelled(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  /// Opens the two-field save form in the card. Resolves `true` once the
  /// password was saved, `false` on Not now.
  Future<bool> _openSaveForm() {
    if (_service == null || !mounted) return Future.value(false);
    final previous = _saveDone;
    if (previous != null && !previous.isCompleted) return previous.future;
    final done = Completer<bool>();
    setState(() {
      _saveDone = done;
      _form = _CredentialForm.save;
      _errorKey = '';
    });
    return done.future;
  }

  void _closeForm({required bool saved}) {
    _first.clear();
    _second.clear();
    final done = _saveDone;
    _saveDone = null;
    if (mounted) {
      setState(() {
        _form = _CredentialForm.none;
        _errorKey = '';
        _saving = false;
      });
    }
    if (done != null && !done.isCompleted) done.complete(saved);
  }

  Future<void> _save() async {
    final service = _service;
    if (service == null || _saving) return;
    final a = _first.text;
    final b = _second.text;
    if (a.trim().isEmpty) {
      setState(() => _errorKey = 'empty');
      return;
    }
    if (a != b) {
      setState(() => _errorKey = 'mismatch');
      return;
    }
    setState(() => _saving = true);
    // Out of the fields before the save completes: nothing typed outlives
    // the save.
    _first.clear();
    _second.clear();
    await service.saveSudoPassword(_connectionIdentity, a);
    if (!mounted) {
      _closeForm(saved: true);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(context.l10n.agent_sudo_saved_snackbar)),
    );
    _closeForm(saved: true);
    await _refresh();
  }

  void _clear() {
    if (_service == null || !mounted) return;
    // A save form waiting on an answer is closed as Not now.
    if (_form == _CredentialForm.save) _closeForm(saved: false);
    setState(() => _form = _CredentialForm.clearConfirm);
  }

  Future<void> _confirmClear() async {
    final service = _service;
    if (service == null) return;
    setState(() => _form = _CredentialForm.none);
    await service.clearSudoPassword(_connectionIdentity);
    await service.setAutoAnswerEnabled(_connectionIdentity, false);
    await service.setFetchEnabled(_connectionIdentity, false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.l10n.agent_sudo_cleared_snackbar)),
      );
    }
    await _refresh();
  }

  Widget _saveForm(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: passwordKey,
            controller: _first,
            autofocus: true,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            enabled: !_saving,
            decoration: InputDecoration(
              labelText: l10n.agent_sudo_password_dialog_hint,
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: confirmKey,
            controller: _second,
            obscureText: true,
            autocorrect: false,
            enableSuggestions: false,
            enableIMEPersonalizedLearning: false,
            enabled: !_saving,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _save(),
            decoration: InputDecoration(
              labelText: l10n.agent_sudo_password_confirm_hint,
            ),
          ),
          if (_errorKey.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(
              _errorKey == 'mismatch'
                  ? l10n.agent_sudo_password_mismatch
                  : l10n.agent_sudo_password_empty,
              style: TextStyle(color: scheme.error),
            ),
          ],
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                key: notNowKey,
                onPressed: _saving ? null : () => _closeForm(saved: false),
                child: Text(l10n.agent_sudo_not_now),
              ),
              FilledButton(
                key: saveKey,
                onPressed: _saving ? null : _save,
                child: Text(l10n.save),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _clearConfirm(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            l10n.agent_sudo_clear_confirm,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              TextButton(
                key: clearCancelKey,
                onPressed: () => setState(() => _form = _CredentialForm.none),
                child: Text(l10n.cancel),
              ),
              FilledButton(
                key: clearConfirmKey,
                onPressed: _confirmClear,
                child: Text(l10n.agent_sudo_clear),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    return Card(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            leading: TonalIcon(
              Icons.lock_outline,
              tone: (scheme.secondaryContainer, scheme.onSecondaryContainer),
            ),
            title: Text(l10n.agent_sudo_credential_title),
            subtitle: Text(
              _saved
                  ? l10n.agent_sudo_credential_subtitle_saved
                  : l10n.agent_sudo_credential_subtitle_not_saved,
            ),
          ),
          SwitchListTile(
            secondary: TonalIcon(
              Icons.bolt_outlined,
              tone: (scheme.tertiaryContainer, scheme.onTertiaryContainer),
            ),
            title: Text(l10n.agent_sudo_auto_answer),
            subtitle: Text(l10n.agent_sudo_auto_answer_subtitle),
            value: _autoAnswer,
            onChanged: _onAutoAnswerChanged,
          ),
          SwitchListTile(
            secondary: TonalIcon(
              Icons.download_outlined,
              tone: (scheme.errorContainer, scheme.onErrorContainer),
            ),
            title: Text(l10n.agent_sudo_fetch),
            subtitle: Text(l10n.agent_sudo_fetch_subtitle),
            value: _fetch,
            onChanged: _onFetchChanged,
          ),
          ListTile(
            leading: const Icon(Icons.key_outlined),
            title: Text(l10n.agent_sudo_save),
            onTap: _openSaveForm,
          ),
          if (_form == _CredentialForm.save) _saveForm(context),
          ListTile(
            leading: const Icon(Icons.delete_outline),
            title: Text(l10n.agent_sudo_clear),
            enabled: _saved,
            onTap: _clear,
          ),
          if (_form == _CredentialForm.clearConfirm) _clearConfirm(context),
          ExpansionTile(
            leading: const Icon(Icons.history),
            title: Text(l10n.agent_sudo_audit_title),
            children: _audit.isEmpty
                ? [
                    ListTile(
                      dense: true,
                      title: Text(
                        l10n.agent_sudo_audit_empty,
                        style: TextStyle(color: scheme.onSurfaceVariant),
                      ),
                    ),
                  ]
                : _audit.reversed
                      .map(
                        (entry) => ListTile(
                          dense: true,
                          title: Text(entry.connectionLabel),
                          subtitle: Text(
                            '${entry.kind == AgentSudoAuditEntry.kindFetch ? l10n.agent_sudo_audit_kind_fetch : l10n.agent_sudo_audit_kind_auto} · ${DateTime.fromMillisecondsSinceEpoch(entry.timestampMillis).toLocal()} · ${entry.requestId}',
                          ),
                        ),
                      )
                      .toList(),
          ),
        ],
      ),
    );
  }
}
