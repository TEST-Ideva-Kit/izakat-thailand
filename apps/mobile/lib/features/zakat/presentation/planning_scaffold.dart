/// The scaffold of every Zakat planning screen and its provisional banner
/// (004 T016, FR-001, FR-023, FR-025; plan "Presentation and wording").
///
/// [PlanningScaffold] always renders [ProvisionalBanner] above the content:
/// "Based on the assets and amounts you selected.", the provisional label
/// and the unapproved-policy label with the policy ID. The banner has no
/// dismiss action, is read by screen readers as one notice, and scrolls
/// with the content so enlarged text never clips it. Planning screens never
/// build a `Scaffold` themselves (release-scope rule 6).
library;

import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ledger/presentation/private_text_field.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class PlanningKeys {
  static const banner = ValueKey<String>('planning-banner');
  static const updating = ValueKey<String>('planning-updating');
  static const unavailable = ValueKey<String>('planning-unavailable');
}

/// The non-dismissible provisional notice.
class ProvisionalBanner extends StatelessWidget {
  const ProvisionalBanner({super.key, required this.policyId});

  /// The policy the results are evaluated under.
  final String policyId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    final text = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: scheme.onTertiaryContainer);
    return Semantics(
      container: true,
      child: MergeSemantics(
        child: Card(
          key: PlanningKeys.banner,
          margin: EdgeInsets.zero,
          color: scheme.tertiaryContainer,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.info_outline,
                    color: scheme.onTertiaryContainer,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        l10n.zakatPlanningBannerTitle,
                        style: text?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 4),
                      Text(l10n.zakatPlanningSelectedScopeLabel, style: text),
                      Text(l10n.zakatPlanningProvisionalLabel, style: text),
                      Text(
                        l10n.zakatPlanningUnapprovedPolicyLabel(policyId),
                        style: text,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A planning screen: app bar, then the banner and [body] in one scroll.
class PlanningScaffold extends StatelessWidget {
  const PlanningScaffold({
    super.key,
    required this.title,
    required this.policyId,
    required this.body,
  });

  final String title;
  final String policyId;
  final Widget body;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(title)),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProvisionalBanner(policyId: policyId),
                const SizedBox(height: 16),
                body,
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

/// "Updating…": the previous result stays visible and is marked (FR-011).
class PlanningUpdatingLine extends StatelessWidget {
  const PlanningUpdatingLine({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Row(
      key: PlanningKeys.updating,
      children: [
        const ExcludeSemantics(child: Icon(Icons.sync)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(AppLocalizations.of(context).zakatPlanningUpdating),
        ),
      ],
    ),
  );
}

/// Keys of the reason dialog (non-financial).
abstract final class ReasonDialogKeys {
  static const field = ValueKey<String>('reason-dialog-field');
  static const confirm = ValueKey<String>('reason-dialog-confirm');
  static const cancel = ValueKey<String>('reason-dialog-cancel');
}

/// Asks for a required reason (replace, retire, withdraw, void). Returns
/// the trimmed reason, or null when cancelled.
Future<String?> askReason(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) => showDialog<String>(
  context: context,
  builder: (context) => _ReasonDialog(title: title, body: body, action: action),
);

class _ReasonDialog extends StatefulWidget {
  const _ReasonDialog({
    required this.title,
    required this.body,
    required this.action,
  });

  final String title;
  final String body;
  final String action;

  @override
  State<_ReasonDialog> createState() => _ReasonDialogState();
}

class _ReasonDialogState extends State<_ReasonDialog> {
  String _reason = '';
  bool _missing = false;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(widget.body),
            PrivateTextField(
              key: ReasonDialogKeys.field,
              decoration: InputDecoration(
                labelText: l10n.zakatPlanningReasonLabel,
                errorText: _missing ? l10n.zakatPlanningReasonRequired : null,
              ),
              onChanged: (v) => setState(() {
                _reason = v;
                _missing = false;
              }),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          key: ReasonDialogKeys.cancel,
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.zakatPlanningCancelAction),
        ),
        FilledButton(
          key: ReasonDialogKeys.confirm,
          onPressed: () {
            final reason = _reason.trim();
            if (reason.isEmpty) {
              setState(() => _missing = true);
            } else {
              Navigator.of(context).pop(reason);
            }
          },
          child: Text(widget.action),
        ),
      ],
    );
  }
}
