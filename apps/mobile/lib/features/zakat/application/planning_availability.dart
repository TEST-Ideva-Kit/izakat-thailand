/// The planning availability guard (004 T013, FR-001; contracts,
/// "Availability guard").
///
/// Planning results are enabled only under an approved policy version, or
/// in the synthetic-data prototype build. Otherwise the planning section
/// shows only an explanation. This is ordinary release-mode logic: it is
/// evaluated in every build mode and never relies on debug assertions.
/// Enabling non-provisional results needs an approved version (deferred
/// task T002, 003 T003). Pure Dart.
library;

import '../domain/policy_version.dart';

/// The build designation injected from the app wiring
/// (`validation/prerequisites.md`, "Synthetic-prototype designation").
enum PlanningBuild {
  /// Every build of this increment: synthetic data only, results always
  /// labelled provisional.
  syntheticPrototype,

  /// Any build meant for real data.
  distributable,
}

enum PlanningAvailabilityStatus {
  enabled,

  /// The policy is unapproved and the build is not the synthetic-data
  /// prototype: only the explanation is shown.
  disabledUnapprovedPolicy,
}

abstract final class PlanningAvailability {
  /// `enabled` only for an approved [policy] or the synthetic-data
  /// prototype [build]; `disabledUnapprovedPolicy` otherwise.
  static PlanningAvailabilityStatus resolve(
    PolicyVersion policy,
    PlanningBuild build,
  ) => policy.isApproved || build == PlanningBuild.syntheticPrototype
      ? PlanningAvailabilityStatus.enabled
      : PlanningAvailabilityStatus.disabledUnapprovedPolicy;
}
