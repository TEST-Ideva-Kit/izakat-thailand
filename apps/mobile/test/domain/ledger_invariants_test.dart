// T015: deterministic invariant suites over seeded synthetic ledgers.
// Seeds are fixed in test/fixtures/ledger_cases.dart; a failing seed is
// printed in the failure reason and must be appended to regressionSeeds.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/core/money/money.dart';
import 'package:mobile/core/time/effective_date.dart';
import 'package:mobile/features/ledger/domain/accounts.dart';
import 'package:mobile/features/ledger/domain/aggregation.dart';
import 'package:mobile/features/ledger/domain/entries.dart';
import 'package:mobile/features/ledger/domain/ledger_command.dart';
import 'package:mobile/features/ledger/domain/ledger_models.dart';
import 'package:mobile/features/ledger/domain/replay.dart';
import 'package:mobile/features/ledger/domain/revisions.dart';
import 'package:mobile/features/ledger/domain/selections.dart';

import '../fixtures/ledger_cases.dart';

final List<CalendarDate> _probeDates = [
  day(1, 1),
  day(2, 14),
  day(3, 31),
  day(4, 15),
  day(5, 31),
  day(6, 30),
];

/// A comparable snapshot of every balance, adjustment and issue.
List<Object?> _snapshot(LedgerReplay replay, List<Account> accounts) => [
  for (final a in accounts)
    for (final d in _probeDates)
      switch (replay.balanceAt(a.id, d)) {
        KnownBalance(:final amount, :final contributors) => [
          amount.minorUnits,
          ...contributors,
        ],
        UnknownBalance(:final reason) => reason.name,
      },
  for (final adjustment in replay.adjustments)
    [
      adjustment.observationId.value,
      adjustment.resolved,
      adjustment.delta?.minorUnits,
    ],
  for (final issue in replay.issues) [issue.code.name, ...issue.subjects],
];

void main() {
  group('generated ledgers', () {
    final ledgers = [for (final seed in invariantSeeds) generateLedger(seed)];

    test('generation is reproducible and exercises every command kind', () {
      for (final ledger in ledgers) {
        final again = generateLedger(ledger.seed);
        expect(
          again.history.map((r) => r.revisionToken),
          ledger.history.map((r) => r.revisionToken),
          reason: 'seed ${ledger.seed}',
        );
      }
      final accepted = <String, int>{};
      final rejected = <String, int>{};
      for (final l in ledgers) {
        l.acceptedByKind.forEach(
          (k, v) => accepted[k] = (accepted[k] ?? 0) + v,
        );
        l.rejectedByCode.forEach(
          (k, v) => rejected[k] = (rejected[k] ?? 0) + v,
        );
      }
      expect(
        accepted.keys,
        containsAll([
          'entry',
          'transfer',
          'untracked',
          'refund',
          'transferReversal',
          'resolution',
          'observation',
          'sale',
          'void',
          'entryCorrection',
          'transferCorrection',
        ]),
        reason: '$accepted',
      );
      expect(
        rejected.keys,
        containsAll([
          ReviewIssueCode.beforeOpening.name,
          ReviewIssueCode.negativeBalance.name,
        ]),
        reason: '$rejected',
      );
    });

    test('conservation holds after every admitted step', () {
      for (final seed in invariantSeeds) {
        var checked = 0;
        generateLedger(
          seed,
          onStep: (step, accounts, history) {
            checked++;
            expect(
              conservationGap(accounts, history),
              isNull,
              reason: 'seed $seed step $step',
            );
          },
        );
        expect(checked, greaterThan(10), reason: 'seed $seed');
      }
    });

    test('replay is independent of input order', () {
      for (final ledger in ledgers) {
        final reference = _snapshot(ledger.replay(), ledger.accounts);
        final rng = SeededRandom(ledger.seed ^ 0x5A5A5A5A);
        for (var i = 0; i < 3; i++) {
          final shuffled = rng.shuffled(ledger.history);
          final accountsShuffled = rng.shuffled(ledger.accounts);
          final other = LedgerReplay.run(
            accounts: accountsShuffled,
            revisions: shuffled,
          );
          expect(
            _snapshot(other, ledger.accounts),
            reference,
            reason: 'seed ${ledger.seed}, shuffle $i',
          );
        }
      }
    });

    test('admitted ledgers have no known negatives and resolved coverage', () {
      for (final ledger in ledgers) {
        final codes = ledger.replay().issues.map((i) => i.code).toSet();
        expect(
          codes.intersection({
            ReviewIssueCode.negativeBalance,
            ReviewIssueCode.chronologyUncertain,
            ReviewIssueCode.unresolvedCoverage,
            ReviewIssueCode.coverageCycle,
            ReviewIssueCode.coverageContradiction,
          }),
          isEmpty,
          reason: 'seed ${ledger.seed}',
        );
      }
    });

    test('transfer principal is conserved and fees are the only cost', () {
      for (final ledger in ledgers) {
        for (final r in ledger.current) {
          if (!r.isActive || r.transfer == null) continue;
          final principal = r.movements
              .where((m) => m.role == MovementRole.principal)
              .fold(BigInt.zero, (t, m) => t + m.amount.wideMinorUnits);
          if (r.transfer!.isComplete) {
            expect(principal, BigInt.zero, reason: r.revisionToken);
          } else {
            expect(
              r.movements.where((m) => m.role == MovementRole.principal),
              hasLength(1),
              reason: 'one tracked leg only: ${r.revisionToken}',
            );
          }
          final fees = r.movements.where((m) => m.role == MovementRole.fee);
          expect(
            fees.map((m) => -m.amount.minorUnits),
            r.transfer!.fee == null ? isEmpty : [r.transfer!.fee!.minorUnits],
          );
        }
      }
    });

    test('superseded revisions stay immutable and never count twice', () {
      for (final ledger in ledgers) {
        final current = ledger.current;
        expect(
          current.map((r) => r.operationId).toSet(),
          hasLength(current.length),
        );
        for (final r in current) {
          final trail = auditTrail(r.operationId, ledger.history);
          expect(trail.last, same(r));
          for (var i = 1; i < trail.length; i++) {
            expect(trail[i].parentRevision, trail[i - 1].revision);
            expect(trail[i].reason, isNotNull);
          }
        }
      }
    });

    test('voiding everything returns to the opening values', () {
      for (final ledger in ledgers) {
        var history = [...ledger.history];
        final targets =
            currentRevisions(history)
                .where((r) => r.isActive && r.type != EntryType.opening)
                .toList()
              // Dependents (linked refunds) before their originals.
              ..sort((a, b) {
                final byLink = (b.linkedOperationId == null ? 0 : 1).compareTo(
                  a.linkedOperationId == null ? 0 : 1,
                );
                return byLink != 0
                    ? byLink
                    : a.operationId.value.compareTo(b.operationId.value);
              });
        for (final target in targets) {
          final ctx = context(ledger.accounts, history);
          final plan = planRevision(
            command(
              'void-${target.operationId.value}',
              VoidOperationPayload(
                operationId: target.operationId,
                baseRevision: target.revision,
                reason: 'Synthetic cleanup',
              ),
            ),
            ctx,
          );
          history = [...history, ...planned(plan)];
        }
        final replay = ledger.replay(history);
        final total = ledger.accounts.fold(
          BigInt.zero,
          (t, a) =>
              t +
              knownAmount(replay.balanceAt(a.id, generatedToday))
                  .wideMinorUnits,
        );
        final openings = currentRevisions(history)
            .where((r) => r.type == EntryType.opening)
            .fold(
              BigInt.zero,
              (t, r) => t + r.movements.single.amount.wideMinorUnits,
            );
        expect(total, openings, reason: 'seed ${ledger.seed}');
        final flow = cashFlow(
          revisions: currentRevisions(history),
          groups: const [],
          aggregationRevisions: const [],
          from: day(1, 1),
          to: generatedToday,
        );
        expect(flow.income, isEmpty);
        expect(flow.expense, isEmpty);
        expect(
          history.length,
          ledger.history.length + targets.length,
          reason: 'voids append; nothing is deleted',
        );
      }
    });

    test('a correction and its undo restore balances but stay stale', () {
      var exercised = 0;
      for (final ledger in ledgers) {
        final ctx = ledger.ctx;
        final candidates = ledger.current.where(
          (r) =>
              r.isActive &&
              r.type == EntryType.expense &&
              !ledger.current.any((d) => d.linkedOperationId == r.operationId),
        );
        if (candidates.isEmpty) continue;
        final target = candidates.first;
        final movement = target.movements.single;
        final original = -movement.amount.minorUnits;
        if (original < 2) continue;
        final account = ledger.accounts.firstWhere(
          (a) => a.id == movement.accountId,
        );
        final replay = ledger.replay();
        final selection = valid(
          confirmSelection(
            id: 'sel',
            account: account,
            effectiveDate: on(6, 30),
            mode: SelectionMode.specified,
            specifiedAmount: Money(thb, minorUnits: 0),
            balance: replay.balanceAt(account.id, generatedToday),
            recordedAtUtc: auditTime,
          ),
        );
        EntryPayload expenseOf(int minor) => EntryPayload(
          type: RoutineEntryType.expense,
          accountId: account.id,
          amount: Money(thb, minorUnits: minor),
          effectiveDate: target.effectiveDate,
        );
        final first = admit(
          planRevision(
            command(
              'fix',
              ReviseOperationPayload(
                operationId: target.operationId,
                baseRevision: target.revision,
                reason: 'Lower',
                replacement: expenseOf(original - 1),
              ),
            ),
            ctx,
          ),
          ctx,
        );
        final afterFirst = [...ledger.history, ...planned(first)];
        final ctx2 = context(ledger.accounts, afterFirst);
        final undo = admit(
          planRevision(
            command(
              'undo',
              ReviseOperationPayload(
                operationId: target.operationId,
                baseRevision: target.revision + 1,
                reason: 'Back',
                replacement: expenseOf(original),
              ),
            ),
            ctx2,
          ),
          ctx2,
        );
        final afterUndo = [...afterFirst, ...planned(undo)];
        final restored = ledger.replay(afterUndo);
        for (final a in ledger.accounts) {
          for (final d in _probeDates) {
            final x = replay.balanceAt(a.id, d);
            final y = restored.balanceAt(a.id, d);
            if (x is KnownBalance) {
              expect(
                (y as KnownBalance).amount,
                x.amount,
                reason: 'seed ${ledger.seed}',
              );
            }
          }
        }
        final anchoredAfter = restored.balanceAt(account.id, generatedToday);
        final value = evaluateSelection(
          history: [selection],
          balance: anchoredAfter,
          asOf: generatedToday,
        );
        // Stale unless a later observation anchors the balance unchanged.
        final anchored = (anchoredAfter as KnownBalance).contributors.every(
          (t) => !t.startsWith('${target.operationId.value}@'),
        );
        expect(
          value,
          anchored ? isA<SelectedAmount>() : isA<StaleSpecified>(),
          reason: 'seed ${ledger.seed}',
        );
        exercised++;
      }
      expect(exercised, greaterThan(invariantSeeds.length ~/ 2));
    });
  });

  group('same-day order', () {
    /// Brute force over every order consistent with known instants.
    (bool all, bool any) bruteForce(int start, List<(int, int?)> items) {
      var all = true;
      var any = false;
      void permute(List<(int, int?)> rest, List<(int, int?)> order) {
        if (rest.isEmpty) {
          var lastInstant = -1;
          for (final (_, instant) in order) {
            if (instant == null) continue;
            if (instant < lastInstant) return;
            lastInstant = instant;
          }
          // Below zero, or below an already negative start.
          final floor = start < 0 ? start : 0;
          var balance = start;
          var dips = false;
          for (final (amount, _) in order) {
            balance += amount;
            if (balance < floor) dips = true;
          }
          all = all && dips;
          any = any || dips;
          return;
        }
        for (var i = 0; i < rest.length; i++) {
          permute([...rest]..removeAt(i), [...order, rest[i]]);
        }
      }

      permute(items, []);
      return (all, any);
    }

    test('negative vs uncertain matches brute force for every order', () {
      final cash = account('cash', type: 'cash');
      var negatives = 0;
      var uncertain = 0;
      var negativeStarts = 0;
      for (final seed in invariantSeeds) {
        final rng = SeededRandom(seed);
        for (var round = 0; round < 8; round++) {
          // Some rounds start from an already negative stored balance.
          final start = rng.chance(30)
              ? -rng.nextInt(200) - 1
              : rng.nextInt(300);
          final count = 1 + rng.nextInt(5);
          final items = [
            for (var i = 0; i < count; i++)
              (
                rng.nextInt(400) - 250,
                rng.chance(40) ? 9 + rng.nextInt(3) : null,
              ),
          ];
          final (all, any) = bruteForce(start, items);
          // Assign IDs in two different orders: results must not change.
          final ids = [for (var i = 0; i < count; i++) 'i$i'];
          for (final names in [ids, ids.reversed.toList(), rng.shuffled(ids)]) {
            final ops = [
              opening(cash, baht(start < 0 ? 0 : start)),
              if (start < 0)
                op('legacy', on(1, 15), [
                  move(cash, start, MovementRole.expense),
                ]),
              for (var i = 0; i < count; i++)
                op(
                  names[i],
                  items[i].$2 == null ? on(2, 1) : at(2, 1, items[i].$2!),
                  [
                    Movement(
                      accountId: cash.id,
                      amount: baht(items[i].$1),
                      role: items[i].$1 < 0
                          ? MovementRole.expense
                          : MovementRole.income,
                    ),
                  ],
                ),
            ];
            final codes = LedgerReplay.run(accounts: [cash], revisions: ops)
                .issues
                .where((i) => i.subjects.last == '2026-02-01')
                .map((i) => i.code)
                .toList();
            final expected = all
                ? [ReviewIssueCode.negativeBalance]
                : any
                ? [ReviewIssueCode.chronologyUncertain]
                : <ReviewIssueCode>[];
            expect(
              codes,
              expected,
              reason: 'seed $seed round $round start $start items $items',
            );
          }
          if (start < 0) negativeStarts++;
          if (all) negatives++;
          if (!all && any) uncertain++;
        }
      }
      expect(negatives, greaterThan(0));
      expect(uncertain, greaterThan(0));
      expect(negativeStarts, greaterThan(0));
    });
  });

  group('idempotency', () {
    test('retries share a digest; new IDs stay separate operations', () {
      final cash = account('cash', type: 'cash');
      for (final seed in invariantSeeds) {
        final rng = SeededRandom(seed);
        final payload = EntryPayload(
          type: rng.chance(50)
              ? RoutineEntryType.income
              : RoutineEntryType.expense,
          accountId: cash.id,
          amount: Money(thb, minorUnits: 1 + rng.nextInt(1000)),
          effectiveDate: on(2, 1 + rng.nextInt(28)),
        );
        final first = command('c-$seed', payload);
        final retry = command('c-$seed', payload, revision: 7);
        expect(retry.payloadDigest, first.payloadDigest);
        final receipt = CommandReceipt(
          commandId: first.id,
          payloadDigest: first.payloadDigest,
          operationIds: [OperationId(first.id.value)],
          resultingRevision: LedgerRevision(1),
        );
        final decision = preflight(
          retry,
          existingReceipt: receipt,
          currentRevision: LedgerRevision(9),
        );
        expect(
          ((decision as RespondWith).result as AlreadyCommitted).receipt,
          same(receipt),
        );
        final changed = command(
          'c-$seed',
          EntryPayload(
            type: payload.type,
            accountId: cash.id,
            amount: Money(thb, minorUnits: payload.amount.minorUnits + 1),
            effectiveDate: payload.effectiveDate,
          ),
        );
        expect(
          ((preflight(
                    changed,
                    existingReceipt: receipt,
                    currentRevision: LedgerRevision(9),
                  ) as RespondWith).result
                  as Conflict)
              .reason,
          ConflictReason.commandIdReused,
        );
        final ctx = context([cash], [opening(cash, baht(100000))]);
        final a = plannedOne(planEntry(first, ctx));
        final b = plannedOne(planEntry(command('d-$seed', payload), ctx));
        expect(a.operationId, isNot(b.operationId));
        expect(a.movements, b.movements);
      }
    });
  });

  group('domain purity', () {
    test('domain primitives import no Flutter, database or network code', () {
      final roots = [
        Directory('lib/core'),
        Directory('lib/features/ledger/domain'),
      ];
      final importPattern = RegExp(
        r'''^\s*(?:import|export)\s+['"]([^'"]+)['"]''',
        multiLine: true,
      );
      const allowedDart = {'dart:core', 'dart:collection', 'dart:math'};
      final offenders = <String>[];
      var files = 0;
      for (final root in roots) {
        for (final entity in root.listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          files++;
          for (final match in importPattern.allMatches(
            entity.readAsStringSync(),
          )) {
            final uri = match.group(1)!;
            final relative = !uri.contains(':');
            if (relative || allowedDart.contains(uri)) continue;
            offenders.add('${entity.path}: $uri');
          }
        }
      }
      expect(files, greaterThanOrEqualTo(16));
      expect(offenders, isEmpty);
    });
  });
}
