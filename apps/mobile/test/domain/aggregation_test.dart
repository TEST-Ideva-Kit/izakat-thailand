// Synthetic THB fixtures for dated portfolio counting representations.
import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/currency_registry.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/selections.dart';

final Currency thb = CurrencyRegistry.bundled.lookup('THB')!;

Money baht(int whole) => Money(thb, minorUnits: whole * 100);

CalendarDate day(int m, int d) => CalendarDate(2026, m, d);

EffectiveDate on(int m, int d) => EffectiveDate.dateOnly(
  date: day(m, d),
  timeZoneId: 'Asia/Bangkok',
  source: DateEvidenceSource.userEntered,
);

T valid<T>(Validated<T> result) => switch (result) {
  Valid<T>(:final value) => value,
  Invalid<T>(:final errors) => fail('expected valid, got $errors'),
};

Account account(String id, {String type = 'investment'}) => valid(
  validateNewAccount(
    id: AccountId(id),
    name: 'Synthetic $id',
    typeCode: type,
    currencyCode: 'THB',
  ),
);

OperationRevision op(
  String id,
  EffectiveDate date,
  List<Movement> movements, {
  int revision = 1,
  EntryType type = EntryType.expense,
}) => OperationRevision(
  operationId: OperationId(id),
  revision: revision,
  parentRevision: revision > 1 ? revision - 1 : null,
  commandId: CommandId('cmd-$id-$revision'),
  type: type,
  state: RecordState.confirmed,
  effectiveDate: date,
  movements: movements,
  source: EntrySource.manual,
  recordedAtUtc: DateTime.utc(2026, 10, 1),
);

Movement move(Account a, int whole, MovementRole role) =>
    Movement(accountId: a.id, amount: baht(whole), role: role);

OperationRevision opening(Account a, int whole, {int revision = 1}) => op(
  'open-${a.id.value}',
  on(1, 1),
  [move(a, whole, MovementRole.opening)],
  type: EntryType.opening,
  revision: revision,
);

SelectionRevision full(Account a, List<OperationRevision> ops) => valid(
  confirmSelection(
    id: 'sel-${a.id.value}',
    account: a,
    effectiveDate: on(1, 1),
    mode: SelectionMode.full,
    balance: ownedBalanceAt(a, ops, day(1, 1)),
    recordedAtUtc: DateTime.utc(2026, 10, 1),
  ),
);

AggregationRevision representation(
  String id,
  Representation rep,
  CalendarDate date, {
  SwitchReconciliation? reconciliation,
}) => AggregationRevision(
  id: id,
  groupId: 'grp',
  effectiveDate: date,
  representation: rep,
  reconciliation: reconciliation,
);

void main() {
  final portfolio = account('portfolio');
  final h1 = account('h1');
  final h2 = account('h2');
  final cash = account('cash', type: 'cash');
  final portfolioGroup = valid(
    defineAggregationGroup(
      id: 'grp',
      totalAccountId: portfolio.id,
      holdingAccountIds: [h1.id, h2.id],
      existingGroups: const [],
    ),
  );
  final accounts = [portfolio, h1, h2, cash];
  final consistent = [
    opening(portfolio, 100000),
    opening(h1, 60000),
    opening(h2, 40000),
    opening(cash, 5000),
  ];
  Map<AccountId, List<SelectionRevision>> allFull(
    List<OperationRevision> ops,
  ) => {
    for (final a in accounts) a.id: [full(a, ops)],
  };

  AggregateView view(
    List<OperationRevision> ops,
    List<AggregationRevision> reps,
    CalendarDate asOf, {
    Map<AccountId, List<SelectionRevision>>? selections,
    List<AggregationGroup>? groups,
  }) => aggregate(
    accounts: accounts,
    revisions: ops,
    selections: selections ?? allFull(ops),
    groups: groups ?? [portfolioGroup],
    aggregationRevisions: reps,
    asOf: asOf,
  );

  group('one counting representation', () {
    test(
      '100,000 total vs 60,000 + 40,000 holdings counts once in both modes',
      () {
        for (final rep in Representation.values) {
          final result = view(consistent, [
            representation('r1', rep, day(1, 1)),
          ], day(2, 1));
          expect(result.recordedWealth, {
            'THB': baht(105000),
          }, reason: rep.name);
          expect(result.selectedKnownSubtotal, {
            'THB': baht(105000),
          }, reason: rep.name);
          expect(result.wealthComplete, isTrue);
          expect(result.selectionComplete, isTrue);
          expect(result.selectionLabel, SelectionLabel.userSelected);
        }
        final totals = view(consistent, [
          representation('r1', Representation.total, day(1, 1)),
        ], day(2, 1));
        expect(totals.countedAccounts, [cash.id, portfolio.id]);
        expect(totals.alternativeAccounts, [h1.id, h2.id]);
        final holdings = view(consistent, [
          representation('r1', Representation.holdings, day(1, 1)),
        ], day(2, 1));
        expect(holdings.countedAccounts, [cash.id, h1.id, h2.id]);
        expect(holdings.alternativeAccounts, [portfolio.id]);
      },
    );

    test('a group without a chosen representation contributes nothing', () {
      final result = view(consistent, const [], day(2, 1));
      expect(result.recordedWealth, {'THB': baht(5000)});
      expect(result.wealthComplete, isFalse);
      expect(result.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.representationNotChosen, ['grp']),
      ]);
      expect(
        result.selectionIssues,
        contains(
          const ReviewIssue(ReviewIssueCode.representationNotChosen, ['grp']),
        ),
      );
    });

    test('grouping is explicit and never inferred from a ticker', () {
      expect(
        defineAggregationGroup(
          id: 'g2',
          totalAccountId: account('other').id,
          holdingAccountIds: [h1.id],
          existingGroups: [portfolioGroup],
        ),
        isA<Invalid<AggregationGroup>>(),
      );
      expect(
        defineAggregationGroup(
          id: 'g3',
          totalAccountId: portfolio.id,
          holdingAccountIds: [portfolio.id],
          existingGroups: const [],
        ),
        isA<Invalid<AggregationGroup>>(),
      );
      expect(
        defineAggregationGroup(
          id: 'g4',
          totalAccountId: portfolio.id,
          holdingAccountIds: const [],
          existingGroups: const [],
        ),
        isA<Invalid<AggregationGroup>>(),
      );
      expect(
        defineAggregationGroup(
          id: 'g5',
          totalAccountId: portfolio.id,
          holdingAccountIds: [h1.id, h1.id],
          existingGroups: const [],
        ),
        isA<Invalid<AggregationGroup>>(),
      );
    });

    test('conflicting membership blocks the affected aggregate', () {
      final other = account('other');
      final conflicting = AggregationGroup(
        id: 'grp-2',
        totalAccountId: other.id,
        holdingAccountIds: [h1.id],
      );
      final result = aggregate(
        accounts: [...accounts, other],
        revisions: [...consistent, opening(other, 60000)],
        selections: allFull(consistent),
        groups: [portfolioGroup, conflicting],
        aggregationRevisions: [
          representation('r1', Representation.holdings, day(1, 1)),
        ],
        asOf: day(2, 1),
      );
      expect(result.recordedWealth, {'THB': baht(5000)});
      expect(result.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.conflictingMembership, [
          'h1',
          'grp',
          'grp-2',
        ]),
      ]);
      expect(
        checkPostingTarget(
          accountId: h1.id,
          effectiveDate: day(2, 1),
          groups: [portfolioGroup, conflicting],
          aggregationRevisions: const [],
        ),
        isA<PostingBlocked>(),
      );
    });

    test('Story 1: undecided investments leave a visibly incomplete 40,000 subtotal', () {
      final c = account('cash40', type: 'cash');
      final fund = account('fund');
      final stocks = account('stocks');
      final ops = [
        opening(c, 40000),
        opening(fund, 120000),
        opening(stocks, 9000),
      ];
      SelectionRevision undecided(Account a) => valid(
        confirmSelection(
          id: 'sel-${a.id.value}',
          account: a,
          effectiveDate: on(1, 1),
          mode: SelectionMode.undecided,
          balance: ownedBalanceAt(a, ops, day(1, 1)),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
      final result = aggregate(
        accounts: [c, fund.archive(), stocks],
        revisions: ops,
        selections: {
          c.id: [full(c, ops)],
          fund.id: [undecided(fund)],
          stocks.id: [undecided(stocks)],
        },
        groups: const [],
        aggregationRevisions: const [],
        asOf: day(1, 1),
      );
      // Archived accounts keep counting toward recorded wealth.
      expect(result.recordedWealth, {'THB': baht(169000)});
      expect(result.wealthComplete, isTrue);
      expect(result.selectedKnownSubtotal, {'THB': baht(40000)});
      expect(result.selectionComplete, isFalse);
      expect(result.selectionIssues, [
        const ReviewIssue(ReviewIssueCode.undecidedSelection, ['fund']),
        const ReviewIssue(ReviewIssueCode.undecidedSelection, ['stocks']),
      ]);
    });

    test('owned joint share is not halved again by the aggregate', () {
      final joint = account('joint', type: 'bank');
      final owned = valid(
        deriveOwnedAmount(
          wholeValue: baht(100000),
          share: valid(parseOwnershipPercent('50')),
        ),
      );
      final ops = [
        op('open-joint', on(1, 1), [
          valid(openingMovement(joint, owned.ownedAmount)),
        ], type: EntryType.opening),
        op('out', on(1, 2), [move(joint, -5000, MovementRole.expense)]),
      ];
      final result = aggregate(
        accounts: [joint],
        revisions: ops,
        selections: {
          joint.id: [full(joint, ops)],
        },
        groups: const [],
        aggregationRevisions: const [],
        asOf: day(1, 2),
      );
      expect(result.recordedWealth, {'THB': baht(45000)});
      expect(result.selectedKnownSubtotal, {'THB': baht(45000)});
    });

    test('unknown, stale and excluded selections are reported separately', () {
      final unknown = account('unknown', type: 'bank');
      final ops = [
        ...consistent,
        op('fee', on(1, 10), [move(cash, -10, MovementRole.expense)]),
      ];
      final staleSelection = valid(
        confirmSelection(
          id: 'sel-cash',
          account: cash,
          effectiveDate: on(1, 1),
          mode: SelectionMode.specified,
          specifiedAmount: baht(1000),
          balance: ownedBalanceAt(cash, consistent, day(1, 1)),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
      final excluded = valid(
        confirmSelection(
          id: 'sel-portfolio',
          account: portfolio,
          effectiveDate: on(1, 1),
          mode: SelectionMode.excluded,
          balance: ownedBalanceAt(portfolio, ops, day(1, 1)),
          recordedAtUtc: DateTime.utc(2026, 10, 1),
        ),
      );
      final result = aggregate(
        accounts: [...accounts, unknown],
        revisions: ops,
        selections: {
          cash.id: [staleSelection],
          portfolio.id: [excluded],
        },
        groups: [portfolioGroup],
        aggregationRevisions: [
          representation('r1', Representation.total, day(1, 1)),
        ],
        asOf: day(2, 1),
      );
      expect(result.recordedWealth, {'THB': baht(104990)});
      expect(result.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.unknownBalance, ['unknown']),
      ]);
      expect(result.selectedKnownSubtotal, isEmpty);
      expect(result.excludedAccounts, [portfolio.id]);
      expect(result.selectionIssues, [
        const ReviewIssue(ReviewIssueCode.staleSelection, ['cash']),
        const ReviewIssue(ReviewIssueCode.missingSelection, ['unknown']),
      ]);
    });
  });

  test('two representation revisions on one date require review', () {
    final result = view(consistent, [
      representation('r1', Representation.total, day(1, 1)),
      representation('r2', Representation.holdings, day(1, 1)),
    ], day(2, 1));
    expect(result.recordedWealth, {'THB': baht(5000)});
    expect(result.wealthIssues, [
      const ReviewIssue(ReviewIssueCode.conflictingRepresentation, ['grp']),
    ]);
  });

  group('representation switches', () {
    final mismatched = [
      opening(portfolio, 110000),
      opening(h1, 60000),
      opening(h2, 40000),
      opening(cash, 5000),
    ];
    Map<AccountId, AccountBalance> balancesAt(
      List<OperationRevision> ops,
      CalendarDate date,
    ) => {for (final a in accounts) a.id: ownedBalanceAt(a, ops, date)};

    test('an equal-value switch reconciles', () {
      final result = evaluateSwitch(
        group: portfolioGroup,
        balances: balancesAt(consistent, day(3, 1)),
      );
      expect(
        (result as SwitchReconciled).reconciliation.reconciledValue,
        baht(100000),
      );
    });

    test('a mismatched 110,000 switch is blocked until explained', () {
      final result = evaluateSwitch(
        group: portfolioGroup,
        balances: balancesAt(mismatched, day(3, 1)),
      );
      final needs = result as SwitchNeedsExplanation;
      expect(needs.totalValue, baht(110000));
      expect(needs.holdingsValue, baht(100000));
      expect(needs.difference, baht(10000));

      // An unreconciled switch keeps the aggregate incomplete.
      final reps = [
        representation('r1', Representation.total, day(1, 1)),
        representation('r2', Representation.holdings, day(3, 1)),
      ];
      final blocked = view(mismatched, reps, day(3, 15));
      expect(blocked.wealthComplete, isFalse);
      expect(blocked.wealthIssues, [
        const ReviewIssue(ReviewIssueCode.representationSwitchUnreconciled, [
          'grp',
          'r2',
        ]),
      ]);

      // Unexplained or wrong adjustments do not reconcile.
      expect(
        evaluateSwitch(
          group: portfolioGroup,
          balances: balancesAt(mismatched, day(3, 1)),
          adjustment: ExplainedAdjustment(
            accountId: h2.id,
            amount: baht(10000),
            reason: ' ',
          ),
        ),
        isA<SwitchNeedsExplanation>(),
      );
      expect(
        evaluateSwitch(
          group: portfolioGroup,
          balances: balancesAt(mismatched, day(3, 1)),
          adjustment: ExplainedAdjustment(
            accountId: cash.id,
            amount: baht(10000),
            reason: 'x',
          ),
        ),
        isA<SwitchNeedsExplanation>(),
      );
    });

    test(
      'an explained adjustment reconciles and the aggregate counts once',
      () {
        final adjustment = ExplainedAdjustment(
          accountId: h2.id,
          amount: baht(10000),
          reason: 'Holding statement omitted a synthetic lot',
        );
        // Reconciled as of the close of the day before the switch.
        final result = evaluateSwitch(
          group: portfolioGroup,
          balances: balancesAt(mismatched, day(2, 28)),
          adjustment: adjustment,
        ) as SwitchReconciled;
        expect(result.reconciliation.reconciledValue, baht(110000));
        expect(result.reconciliation.adjustment, adjustment);

        final ops = [
          ...mismatched,
          op('switch-adj', on(3, 1), [
            move(h2, 10000, MovementRole.adjustment),
          ], type: EntryType.reconciliation),
        ];
        final reps = [
          representation('r1', Representation.total, day(1, 1)),
          representation(
            'r2',
            Representation.holdings,
            day(3, 1),
            reconciliation: result.reconciliation,
          ),
        ];
        final after = view(ops, reps, day(3, 15));
        expect(after.wealthComplete, isTrue);
        expect(after.recordedWealth, {'THB': baht(115000)});
        expect(after.selectedKnownSubtotal, {'THB': baht(115000)});
        final before = view(ops, reps, day(2, 1));
        expect(before.recordedWealth, {'THB': baht(115000)});
        expect(before.countedAccounts, [cash.id, portfolio.id]);
      },
    );

    test('new posts use the active representation; history stays correctable', () {
      final reps = [
        representation('r1', Representation.total, day(1, 1)),
        representation('r2', Representation.holdings, day(3, 1)),
      ];
      PostingTarget target(Account a, CalendarDate date) => checkPostingTarget(
        accountId: a.id,
        effectiveDate: date,
        groups: [portfolioGroup],
        aggregationRevisions: reps,
      );
      final blocked = target(portfolio, day(3, 2)) as PostingBlocked;
      expect(
        blocked.issue,
        const ReviewIssue(ReviewIssueCode.inactiveRepresentation, [
          'grp',
          'holdings',
        ]),
      );
      expect(target(h1, day(3, 2)), isA<PostingAllowed>());
      expect(target(cash, day(3, 2)), isA<PostingAllowed>());
      // A correction dated in the period when the total was active is allowed.
      expect(target(portfolio, day(2, 1)), isA<PostingAllowed>());
      expect(target(h1, day(2, 1)), isA<PostingBlocked>());
      // Before any representation is chosen, entry access is preserved.
      expect(
        checkPostingTarget(
          accountId: h1.id,
          effectiveDate: day(2, 1),
          groups: [portfolioGroup],
          aggregationRevisions: const [],
        ),
        isA<PostingAllowed>(),
      );
    });

    test(
      'a historical correction is possible and flags the affected switch',
      () {
        final reconciled = (evaluateSwitch(
          group: portfolioGroup,
          balances: balancesAt(consistent, day(3, 1)),
        ) as SwitchReconciled).reconciliation;
        final reps = [
          representation('r1', Representation.total, day(1, 1)),
          representation(
            'r2',
            Representation.holdings,
            day(3, 1),
            reconciliation: reconciled,
          ),
        ];
        expect(view(consistent, reps, day(3, 15)).wealthComplete, isTrue);

        final corrected = [
          ...consistent.where((o) => o.operationId.value != 'open-portfolio'),
          opening(portfolio, 101000, revision: 2),
        ];
        final historical = view(corrected, reps, day(2, 1));
        expect(historical.recordedWealth, {'THB': baht(106000)});
        final current = view(corrected, reps, day(3, 15));
        expect(current.recordedWealth, {'THB': baht(105000)});
        expect(current.wealthIssues, [
          const ReviewIssue(ReviewIssueCode.representationSwitchUnreconciled, [
            'grp',
            'r2',
          ]),
        ]);
      },
    );
  });

  group('dated cash flow', () {
    final reps = [
      representation('r1', Representation.total, day(1, 1)),
      representation('r2', Representation.holdings, day(3, 1)),
    ];
    final ops = [
      ...consistent,
      op('fee-jan', on(1, 15), [move(portfolio, -100, MovementRole.expense)]),
      // Mirror entry in the then-inactive representation is not counted again.
      op('fee-jan-mirror', on(1, 15), [move(h1, -100, MovementRole.expense)]),
      op('div-mar', on(3, 10), [
        move(h1, 300, MovementRole.income),
      ], type: EntryType.income),
      op('fee-mar-old', on(3, 10), [move(portfolio, -40, MovementRole.fee)]),
      op('salary', on(3, 25), [
        move(cash, 1000, MovementRole.income),
      ], type: EntryType.income),
      op('principal', on(2, 1), [
        move(cash, -500, MovementRole.principal),
        move(portfolio, 500, MovementRole.principal),
      ], type: EntryType.transfer),
    ];

    test('honors the dated representation without copied entries', () {
      final summary = cashFlow(
        revisions: ops,
        groups: [portfolioGroup],
        aggregationRevisions: reps,
        from: day(1, 1),
        to: day(3, 31),
      );
      expect(summary.income, {'THB': baht(1300)});
      expect(summary.expense, {'THB': baht(100)});
      expect(summary.refunds, isEmpty);
      expect(summary.complete, isTrue);

      final january = cashFlow(
        revisions: ops,
        groups: [portfolioGroup],
        aggregationRevisions: reps,
        from: day(1, 1),
        to: day(1, 31),
      );
      expect(january.expense, {'THB': baht(100)});
      expect(january.income, isEmpty);
    });

    test('opening values and transfer principal never enter cash flow', () {
      final summary = cashFlow(
        revisions: ops,
        groups: [portfolioGroup],
        aggregationRevisions: reps,
        from: day(1, 1),
        to: day(2, 28),
      );
      expect(summary.income, isEmpty);
      expect(summary.expense, {'THB': baht(100)});
    });

    test(
      'unchosen representation and unclassified reversals stay incomplete',
      () {
        final unchosen = cashFlow(
          revisions: ops,
          groups: [portfolioGroup],
          aggregationRevisions: const [],
          from: day(1, 1),
          to: day(3, 31),
        );
        expect(unchosen.complete, isFalse);
        expect(unchosen.issues, [
          const ReviewIssue(ReviewIssueCode.representationNotChosen, ['grp']),
        ]);
        expect(unchosen.income, {'THB': baht(1000)});

        final withReversal = cashFlow(
          revisions: [
            ...ops,
            op('rev', on(3, 26), [
              move(cash, 50, MovementRole.reversal),
            ], type: EntryType.reversal),
          ],
          groups: [portfolioGroup],
          aggregationRevisions: reps,
          from: day(3, 1),
          to: day(3, 31),
        );
        expect(withReversal.issues, [
          const ReviewIssue(ReviewIssueCode.cashFlowClassificationPending, [
            'rev',
          ]),
        ]);
      },
    );
  });
}
