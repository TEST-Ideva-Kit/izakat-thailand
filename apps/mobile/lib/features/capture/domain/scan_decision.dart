/// Foreground slip scan decision: what to do on unlock, resume or "Scan now".
/// Wording belongs to the UI's localizations.
/// Pure Dart: no Flutter, IO or network dependency.
library;

/// One version of a discoverable image. The same [id] with another
/// [modified] or [size] is a changed image.
typedef SlipCandidate = ({String id, int modified, int size});

sealed class ScanDecision {
  const ScanDecision();
}

/// Show nothing and read nothing.
final class ScanNothing extends ScanDecision {
  const ScanNothing();
}

/// Ask before reading.
final class ScanPrompt extends ScanDecision {
  ScanPrompt(List<SlipCandidate> slips) : slips = List.unmodifiable(slips);

  /// New or changed images, newest first.
  final List<SlipCandidate> slips;
}

/// Start reading now; the status counts [slips].
final class ScanStart extends ScanDecision {
  ScanStart(List<SlipCandidate> slips) : slips = List.unmodifiable(slips);

  /// New or changed images, newest first.
  final List<SlipCandidate> slips;
}

/// The images in [candidates] whose current version is not in [processed],
/// one per ID (the newest listed), newest first. Ties are ordered by ID.
List<SlipCandidate> newSlips(
  Iterable<SlipCandidate> candidates,
  Set<SlipCandidate> processed,
) {
  final sorted = candidates.toList()
    ..sort((a, b) {
      final byTime = b.modified.compareTo(a.modified);
      if (byTime != 0) return byTime;
      final byId = a.id.compareTo(b.id);
      return byId != 0 ? byId : b.size.compareTo(a.size);
    });
  final ids = <String>{};
  return [
    for (final slip in sorted)
      if (ids.add(slip.id) && !processed.contains(slip)) slip,
  ];
}

/// The decision when the app is unlocked or returns to the foreground.
/// A locked app reads and shows nothing. Declining a prompt records nothing,
/// so the same images are offered again next time.
ScanDecision decideForegroundScan({
  required bool unlocked,
  required bool automatic,
  required Iterable<SlipCandidate> candidates,
  required Set<SlipCandidate> processed,
}) {
  if (!unlocked) return const ScanNothing();
  final slips = newSlips(candidates, processed);
  if (slips.isEmpty) return const ScanNothing();
  return automatic ? ScanStart(slips) : ScanPrompt(slips);
}

/// The decision for "Scan now", which works whatever the automatic setting.
ScanDecision decideScanNow({
  required bool unlocked,
  required Iterable<SlipCandidate> candidates,
  required Set<SlipCandidate> processed,
}) => decideForegroundScan(
  unlocked: unlocked,
  automatic: true,
  candidates: candidates,
  processed: processed,
);

/// [processed] with [slip] recorded, replacing older versions of its ID.
/// Call only after the image has been handled, so interrupted work is
/// offered again.
Set<SlipCandidate> markProcessed(
  Set<SlipCandidate> processed,
  SlipCandidate slip,
) => Set.unmodifiable({...processed.where((done) => done.id != slip.id), slip});
