import 'package:flutter/material.dart';

import '../../../l10n/app_localizations.dart';
import '../../ledger/application/ledger_service.dart';
import '../../ledger/data/ledger_queries.dart';
import '../../ledger/domain/ledger_models.dart';
import '../../ledger/presentation/entry_screen.dart' show entryTypeText;
import '../../ledger/presentation/ledger_format.dart';
import 'category_style.dart';

/// The parent keys this preview by ledger revision and effective date.
class RecentActivity extends StatefulWidget {
  const RecentActivity({
    super.key,
    required this.service,
    required this.ledger,
  });
  final LedgerService service;
  final LedgerView ledger;
  @override
  State<RecentActivity> createState() => _RecentActivityState();
}

class _RecentActivityState extends State<RecentActivity> {
  late final _page = widget.service.queryHistory(
    HistoryFilter(
      to: widget.ledger.asOf,
      types: const {
        EntryType.income,
        EntryType.expense,
        EntryType.transfer,
        EntryType.refund,
        EntryType.reversal,
      },
      newestFirst: true,
    ),
    pageSize: 4,
  );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return FutureBuilder<HistoryResult>(
      future: _page,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox.shrink();
        }
        final page = snapshot.data;
        if (page is! HistoryPage) return ErrorLine(l10n.storageReadFailed);
        if (page.revision != widget.ledger.revision) {
          return const SizedBox.shrink();
        }
        final entries = page.entries;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SectionHeading(l10n.homeActivity),
            if (entries.isEmpty) Text(l10n.homeEmptyActivity),
            for (final (i, e) in entries.indexed) ...[
              if (i == 0 ||
                  entries[i - 1].effectiveDate.date != e.effectiveDate.date)
                Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 4),
                  child: Text(
                    formatDate(context, e.effectiveDate.date),
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              _row(context, e),
            ],
          ],
        );
      },
    );
  }

  Widget _row(BuildContext context, OperationRevision e) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final category = e.categoryId;
    final style = categoryStyle(category);
    final title = category != null && builtInCategoryIcons.containsKey(category)
        ? builtInCategoryName(l10n, category)
        : entryTypeText(l10n, e.type);
    final accounts = e.movements
        .map((m) => widget.ledger.account(m.accountId)?.account.name)
        .nonNulls
        .toSet();
    final details = [
      if (e.note?.trim().isNotEmpty == true) e.note!,
      ...accounts,
    ].join(' · ');
    final label = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: theme.textTheme.titleSmall),
        if (details.isNotEmpty)
          Text(
            details,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.bodySmall,
          ),
      ],
    );
    final amounts = Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final m in e.movements)
          Text(
            formatMoney(context, m.amount),
            style: theme.textTheme.titleSmall,
          ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CircleAvatar(
            radius: 19,
            backgroundColor: style.tint.withValues(alpha: .26),
            foregroundColor: theme.colorScheme.onSurface,
            child: Icon(style.icon, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: LayoutBuilder(
              builder: (context, c) {
                if (c.maxWidth < MediaQuery.textScalerOf(context).scale(215)) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [label, amounts],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: label),
                    const SizedBox(width: 6),
                    Expanded(child: amounts),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
