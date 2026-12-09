import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../expressive/expressive.dart';
import '../l10n/l10n.dart';
import '../models/gemini_routes.dart';
import '../services/gemini_routes_client.dart';
import '../theme/hermes_theme.dart';
import '../widgets/approval_notice.dart';
import '../widgets/hermes_components.dart';
import '../widgets/route_labels.dart';
import '../widgets/settings_group.dart';
import 'package:hermes_android/core/theme/hermes_icons.dart';

/// Settings → Model → Gemini (openspec gemini-chat-routes GR20,
/// gemini-route-settings): Antigravity on the subscription and the metered
/// Gemini API, each with its billing labels. The page shows and stores only
/// the key's 1Password reference, never the key.
class GeminiSettingsScreen extends StatefulWidget {
  const GeminiSettingsScreen({required this.source, super.key});

  final GeminiRoutesSource source;

  static const apiSwitchKey = Key('gemini-api-switch');
  static const keyRefFieldKey = Key('gemini-key-ref');
  static const testKey = Key('gemini-key-test');
  static const budgetFieldKey = Key('gemini-budget');
  static const atLimitKey = Key('gemini-at-limit');
  static Key allowKey(String use) => ValueKey<String>('gemini-allow-$use');

  @override
  State<GeminiSettingsScreen> createState() => _GeminiSettingsScreenState();
}

class _GeminiSettingsScreenState extends State<GeminiSettingsScreen> {
  GeminiRoutes? _routes;
  bool _loading = true;
  bool _saving = false;
  bool _testing = false;
  String? _loadError;
  String? _saveError;
  String? _refError;
  GeminiKeyTestResult? _test;
  final _keyRef = TextEditingController();
  final _budget = TextEditingController();

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  @override
  void dispose() {
    _keyRef.dispose();
    _budget.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final routes = await widget.source.getRoutes();
      if (!mounted) return;
      setState(() {
        _show(routes);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  void _show(GeminiRoutes routes) {
    _routes = routes;
    _keyRef.text = routes.geminiApi.keyRef;
    final budget = routes.geminiApi.budget;
    if (budget != null) _budget.text = budget.monthlyUsd.toStringAsFixed(2);
  }

  /// Sends one `gemini.routes.set` body; the page then shows what the
  /// gateway stored, or its reason for refusing.
  Future<bool> _apply(Map<String, dynamic> changes) async {
    setState(() {
      _saving = true;
      _saveError = null;
    });
    try {
      final routes = await widget.source.setRoutes(changes);
      if (!mounted) return true;
      setState(() => _show(routes));
      return true;
    } catch (e) {
      if (!mounted) return false;
      setState(() => _saveError = e.toString());
      return false;
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _setApi(Map<String, dynamic> changes) =>
      _apply({'gemini_api': changes});

  /// The reference typed in the field, or null (with the field's error set)
  /// when it is empty or not an `op://` reference. A pasted key is never
  /// sent: it fails this check before anything leaves the phone.
  String? _validReference() {
    final ref = _keyRef.text.trim();
    final error = ref.isEmpty
        ? context.l10n.gemini_key_ref_needed
        : !isOnePasswordReference(ref)
        ? context.l10n.gemini_key_ref_invalid
        : null;
    setState(() => _refError = error);
    return error == null ? ref : null;
  }

  bool get _refChanged =>
      _keyRef.text.trim() != (_routes?.geminiApi.keyRef ?? '');

  Future<void> _toggleApi(bool on) async {
    if (!on) {
      await _setApi({'enabled': false});
      return;
    }
    // Turning on needs a reference: without one the switch stays off and
    // the field asks for it.
    final ref = _validReference();
    if (ref == null) return;
    await _setApi({if (_refChanged) 'key_ref': ref, 'enabled': true});
  }

  Future<void> _saveReference() async {
    final ref = _validReference();
    if (ref == null || !_refChanged) return;
    setState(() => _test = null);
    await _setApi({'key_ref': ref});
  }

  Future<void> _testKey() async {
    final ref = _validReference();
    if (ref == null) return;
    if (_refChanged) {
      final saved = await _apply({
        'gemini_api': {'key_ref': ref},
      });
      if (!saved) return;
    }
    setState(() {
      _testing = true;
      _test = null;
    });
    try {
      final result = await widget.source.testKey();
      if (!mounted) return;
      setState(() => _test = result);
    } catch (e) {
      if (!mounted) return;
      setState(
        () => _test = GeminiKeyTestResult(
          ok: false,
          state: GeminiKeyState.unknown,
          message: e.toString(),
        ),
      );
    } finally {
      if (mounted) setState(() => _testing = false);
    }
    // The key state and listed models changed on the gateway.
    try {
      final routes = await widget.source.getRoutes();
      if (mounted) setState(() => _routes = routes);
    } catch (_) {
      // The verdict above stands; the page refreshes on the next load.
    }
  }

  Future<void> _saveBudget() async {
    final value = double.tryParse(_budget.text.trim().replaceAll(',', '.'));
    if (value == null || value < 0) return;
    if (value == _routes?.geminiApi.budget?.monthlyUsd) return;
    await _setApi({'monthly_usd': value});
  }

  Future<String?> _pickOne(
    String title,
    List<(String, String)> options,
    String selected,
  ) => showDialog<String>(
    context: context,
    builder: (context) => SimpleDialog(
      title: Text(title),
      children: [
        for (final (value, label) in options)
          ListTile(
            title: Text(label),
            trailing: value == selected ? const Icon(HermesIcons.check) : null,
            onTap: () => Navigator.of(context).pop(value),
          ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(
        actions: [
          IconButton(
            icon: const Icon(HermesIcons.refresh),
            onPressed: _loading ? null : _load,
            tooltip: l10n.refresh,
          ),
        ],
      ),
      body: HeaderNoticeArea(child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    final l10n = context.l10n;
    if (_loading) return const Center(child: ExpressiveLoadingIndicator());
    final routes = _routes;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        HermesSpacing.lg,
        0,
        HermesSpacing.lg,
        HermesSpacing.xl,
      ),
      children: [
        LargeHeader(
          title: l10n.gemini_settings_title,
          padding: const EdgeInsets.fromLTRB(4, 0, 4, HermesSpacing.lg),
        ),
        if (routes == null)
          ErrorState(
            title: l10n.failed_to_load_settings,
            message: _loadError ?? '',
            onRetry: _load,
          )
        else ...[
          _buildAntigravity(context, routes.antigravity),
          _buildGeminiApi(context, routes.geminiApi),
        ],
      ],
    );
  }

  // -- Antigravity --------------------------------------------------------

  Widget _buildAntigravity(BuildContext context, AntigravityRoute route) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final (status, instruction, icon, tone) = !route.found
        ? (
            l10n.gemini_status_not_installed,
            l10n.gemini_install_instruction,
            HermesIcons.download,
            (scheme.errorContainer, scheme.onErrorContainer),
          )
        : route.signedIn == false
        ? (
            l10n.gemini_status_not_signed_in,
            // An API-key sign-in is refused with its own sentence.
            route.error != null && route.error!.contains('API key')
                ? route.error!
                : l10n.gemini_sign_in_instruction,
            HermesIcons.login,
            (scheme.errorContainer, scheme.onErrorContainer),
          )
        : route.signedIn == true
        ? (
            l10n.gemini_status_ready,
            route.version == null ? null : 'agy ${route.version}',
            HermesIcons.checkCircle,
            (scheme.primaryContainer, scheme.onPrimaryContainer),
          )
        : (
            l10n.gemini_status_unknown,
            l10n.gemini_status_unknown_detail,
            HermesIcons.help,
            (scheme.surfaceContainerHighest, scheme.onSurfaceVariant),
          );
    final defaultLabel = route.defaultModel.isEmpty
        ? l10n.gemini_agy_default
        : route.defaultModel;
    final minutes = (route.idleTimeoutSeconds / 60).round();
    return SettingsGroup(
      title: l10n.gemini_antigravity,
      children: [
        _labelsTile(context, route.labels, l10n.gemini_antigravity_summary),
        ListTile(
          key: const Key('gemini-antigravity-status'),
          leading: TonalIcon(icon, tone: tone),
          title: Text(status),
          subtitle: instruction == null ? null : Text(instruction),
        ),
        ListTile(
          leading: const TonalIcon(HermesIcons.smartToy),
          title: Text(l10n.gemini_default_model),
          subtitle: Text(defaultLabel),
          trailing: const Icon(HermesIcons.chevronRight),
          enabled: !_saving && route.models.isNotEmpty,
          onTap: () async {
            final picked = await _pickOne(l10n.gemini_default_model, [
              for (final model in route.models) (model, model),
            ], route.defaultModel);
            if (picked != null && picked != route.defaultModel) {
              await _apply({
                'antigravity': {'default_model': picked},
              });
            }
          },
        ),
        ListTile(
          leading: const TonalIcon(HermesIcons.timer),
          title: Text(l10n.gemini_idle_timeout),
          subtitle: Text(l10n.gemini_minutes(minutes)),
          trailing: const Icon(HermesIcons.chevronRight),
          enabled: !_saving,
          onTap: () async {
            const choices = [10, 30, 60, 120, 240];
            final picked = await _pickOne(l10n.gemini_idle_timeout, [
              for (final m in choices) ('$m', l10n.gemini_minutes(m)),
            ], '$minutes');
            if (picked != null && picked != '$minutes') {
              await _apply({
                'antigravity': {'idle_timeout_seconds': int.parse(picked) * 60},
              });
            }
          },
        ),
      ],
    );
  }

  Widget _labelsTile(
    BuildContext context,
    List<RouteLabel> labels,
    String summary,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RouteLabelRow(labels: labels),
          const SizedBox(height: HermesSpacing.sm),
          Text(
            summary,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // -- Gemini API ---------------------------------------------------------

  Widget _buildGeminiApi(BuildContext context, GeminiApiRoute route) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final budget = route.budget;
    return SettingsGroup(
      title: l10n.gemini_api,
      children: [
        _labelsTile(
          context,
          route.labels,
          '${l10n.gemini_paid_per_call} ${l10n.gemini_estimate_note}',
        ),
        SwitchListTile(
          key: GeminiSettingsScreen.apiSwitchKey,
          title: Text(l10n.gemini_api_switch),
          subtitle: route.enabled && route.unavailableReason != null
              ? Text(localizedRouteReason(l10n, route.unavailableReason!))
              : null,
          value: route.enabled,
          onChanged: _saving ? null : _toggleApi,
        ),
        _buildKeyRef(context, route),
        ListTile(
          leading: const TonalIcon(HermesIcons.smartToy),
          title: Text(l10n.gemini_default_model),
          subtitle: Text(route.defaultModel),
          trailing: const Icon(HermesIcons.chevronRight),
          enabled: !_saving && route.models.isNotEmpty,
          onTap: () async {
            final picked = await _pickOne(l10n.gemini_default_model, [
              for (final model in route.models) (model, model),
            ], route.defaultModel);
            if (picked != null && picked != route.defaultModel) {
              await _setApi({'default_model': picked});
            }
          },
        ),
        _buildAllow(context, route),
        Padding(
          padding: const EdgeInsets.all(HermesSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: GeminiSettingsScreen.budgetFieldKey,
                controller: _budget,
                enabled: !_saving,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: l10n.gemini_budget,
                  helperText: l10n.gemini_budget_note,
                  helperMaxLines: 2,
                ),
                onSubmitted: (_) => _saveBudget(),
                onTapOutside: (_) => unawaited(_saveBudget()),
              ),
              if (budget != null) ...[
                const SizedBox(height: HermesSpacing.lg),
                GeminiBudgetMeter(budget: budget),
                const SizedBox(height: HermesSpacing.xs),
                Text(
                  l10n.gemini_tokens_this_month(
                    budget.totalTokens,
                    budget.calls,
                  ),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (budget != null) _buildAtLimit(context, budget),
      ],
    );
  }

  Widget _buildKeyRef(BuildContext context, GeminiApiRoute route) {
    final l10n = context.l10n;
    final scheme = Theme.of(context).colorScheme;
    final test = _test;
    return Padding(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_saveError != null) InlineErrorBanner(message: _saveError!),
          TextField(
            key: GeminiSettingsScreen.keyRefFieldKey,
            controller: _keyRef,
            enabled: !_saving,
            autocorrect: false,
            enableSuggestions: false,
            keyboardType: TextInputType.url,
            decoration: InputDecoration(
              labelText: l10n.gemini_key_ref_label,
              hintText: l10n.gemini_key_ref_hint,
              helperText: l10n.gemini_key_ref_helper,
              helperMaxLines: 2,
              errorText: _refError,
              errorMaxLines: 2,
            ),
            onChanged: (_) {
              if (_refError != null) setState(() => _refError = null);
            },
            onSubmitted: (_) => _saveReference(),
          ),
          const SizedBox(height: HermesSpacing.sm),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: HermesSpacing.sm,
            children: [
              TextButton(
                onPressed: _saving ? null : _saveReference,
                child: Text(l10n.save),
              ),
              FilledButton.tonal(
                key: GeminiSettingsScreen.testKey,
                onPressed: _saving || _testing ? null : _testKey,
                child: Text(l10n.gemini_key_test),
              ),
            ],
          ),
          if (test != null) ...[
            const SizedBox(height: HermesSpacing.sm),
            if (test.ok)
              Row(
                children: [
                  Icon(HermesIcons.checkCircle, color: scheme.primary),
                  const SizedBox(width: HermesSpacing.sm),
                  Expanded(
                    child: Text(
                      l10n.gemini_key_works,
                      style: Theme.of(
                        context,
                      ).textTheme.bodyMedium?.copyWith(color: scheme.onSurface),
                    ),
                  ),
                ],
              )
            else
              InlineErrorBanner(
                message: switch (test.state) {
                  GeminiKeyState.refused => l10n.gemini_key_refused,
                  GeminiKeyState.unreachable => l10n.gemini_key_unreachable,
                  _ => localizedRouteReason(l10n, test.message),
                },
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildAllow(BuildContext context, GeminiApiRoute route) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final enabled = route.enabled && !_saving;
    Widget allowSwitch(String use, String title, String detail, bool value) =>
        SwitchListTile(
          key: GeminiSettingsScreen.allowKey(use),
          title: Text(title),
          subtitle: Text(detail),
          value: value,
          onChanged: enabled
              ? (on) => _setApi({
                  'allow': {use: on},
                })
              : null,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            HermesSpacing.lg,
            HermesSpacing.lg,
            HermesSpacing.lg,
            0,
          ),
          child: Semantics(
            header: true,
            child: Text(
              l10n.gemini_use_for,
              style: theme.textTheme.titleSmall?.copyWith(
                color: theme.colorScheme.onSurface,
              ),
            ),
          ),
        ),
        allowSwitch(
          'chat',
          l10n.gemini_use_chats,
          l10n.gemini_use_chats_detail,
          route.allow.chat,
        ),
        allowSwitch(
          'delegation',
          l10n.gemini_use_delegation,
          l10n.gemini_use_delegation_detail,
          route.allow.delegation,
        ),
        allowSwitch(
          'background',
          l10n.gemini_use_background,
          l10n.gemini_use_background_detail,
          route.allow.background,
        ),
      ],
    );
  }

  Widget _buildAtLimit(BuildContext context, GeminiBudget budget) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.all(HermesSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.gemini_at_limit,
            style: theme.textTheme.titleSmall?.copyWith(
              color: theme.colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: HermesSpacing.sm),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<GeminiAtLimit>(
              key: GeminiSettingsScreen.atLimitKey,
              segments: [
                ButtonSegment(
                  value: GeminiAtLimit.stop,
                  label: Text(l10n.gemini_at_limit_stop),
                ),
                ButtonSegment(
                  value: GeminiAtLimit.fallback,
                  label: Text(l10n.gemini_at_limit_fallback),
                ),
              ],
              selected: {budget.atLimit},
              onSelectionChanged: _saving
                  ? null
                  : (choice) => _setApi({'at_limit': choice.single.name}),
            ),
          ),
          if (budget.fallbackModel.isNotEmpty) ...[
            const SizedBox(height: HermesSpacing.sm),
            Text(
              l10n.gemini_fallback_model(
                budget.fallbackModel,
                budget.fallbackProvider,
              ),
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
