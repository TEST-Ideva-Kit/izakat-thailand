# Internal pilot 1 — candidate checkpoint

Date: 2026-11-09. Goal: prepare a signed, identifiable sample-data Android candidate and feedback materials for physical-phone acceptance testing.

**Local preparation passed. Tester entry gates remain open. No APK has been distributed and no participant has been contacted.**

## Artifact and provenance

- App/package: iZakat, `com.izakat.mobile`, version **1.0.0+2**.
- Rename: this candidate predates the 2026-12-24 rename to JaiZakat (`com.jaizakat.app`). Later candidates use the new package, so they install as a separate app and do not update this one.
- APK: workspace `pilot-builds/internal-pilot-1/tester-package/izakat-internal-pilot-1-1.0.0-build2.apk`, 167,799,140 bytes.
- SHA-256: `88cfa8f635d51a6c35d3f9b3a5767f3710d71bfb26ef4ae6d2ba6dbc7659e7d8`.
- Pilot certificate SHA-256: `6e31719addd5abda0a7b275d1636a9c6f59805e9bd1263f3956544b29c89dafa`; APK signature verified and compared with the retained key's certificate.
- Source base: `c92ad9896e441a51f155c3f54cd2037d95363f16` plus uncommitted mobile changes. This is not a clean-commit release.
- Source overlay digest: `85aa1b4e79d802005d7260585b90afd7dfd495b9ddb85c66ff8cfdf5aaa645e7`. Exact modified files, hashes, patch and new test file are retained in workspace `pilot-builds/internal-pilot-1/evidence/`; `tester-package/candidate.json` records configuration/source/lockfile hashes and toolchain details. Other pre-existing repository changes are preserved.
- Toolchain: Flutter 3.47.7 / Dart 3.13.5, Gradle 9.3.1, AGP 9.1.0; artifact inspection uses Android build-tools 37.0.0. APK min/target SDK: 24/36. Bundled ABIs: arm64-v8a, armeabi-v7a, x86_64.
- Private signing material remains outside the application repository. No key or password is in the tester package. External disaster-recovery custody is not established yet.

The tester package contains the APK, checksum, [tester guide](tester-guide.md) copy and public candidate metadata. Raw logs/source overlay are separate maintainer evidence; do not share the evidence or signing directories with testers.

## Fresh evidence

All logs below are retained in workspace `pilot-builds/internal-pilot-1/evidence/`.

| Check | Result | Evidence |
|---|---|---|
| Source formatting | 284 non-generated Dart files, 0 changes required | `format.log` |
| Static analysis | No issues found | `analysis.log` |
| Full host suite | **1,748 passed**, final unchanged source | `host-tests.log` |
| Backup version/composition | Focused production-composition backup/restore test passed | `backup-version-test.log` |
| Import adapters/cancellation | 13 tests passed; size-cap stream fixture now respects backpressure and stops at chunk 4 | `delivery-test.log` |
| Device-check script | Four mocked cases passed: inaccessible/malformed socket tables, owned socket and pending manual checks | `shell-tests.log`; `apps/mobile/test/tool/android_release_checks_test.sh` |
| Missing signing credentials | Release rejected before compilation with a credential-free error | `missing-key.log` |
| Development without release key | Debug/profile prerequisites passed | `development-signing.log` |
| Release APK | Signed release build succeeded; certificate matched retained pilot key | `build.log`, `signer.txt` |
| Manifest boundary | Correct package/build, API 24 minimum, no INTERNET permission | `badging.txt`, `permissions.txt`, `manifest.txt` |

The shell regression log is empty on success; its process returned 0. Real device script exits 1 for failed/inconclusive evidence and 2 for pending manual checks. Mocked results are not physical-device evidence.

Earlier preparation attempts exposed missing Dart on PATH, a version edit during a running baseline, a stale dev-plugin registrant with `--no-pub`, a timing-dependent stream fixture, and a prerelease version incompatible with the existing backup format. Final evidence above uses the documented toolchain PATH, sequential execution, the numeric backup-compatible version and the corrected fixture. No backup-format or runtime money-calculation changes were introduced.

Existing build warnings about the OCR plugin's legacy Kotlin integration remain a future toolchain maintenance risk; no dependency upgrade was made for this pilot.

## Gates before invitations

| Gate | Status / next evidence |
|---|---|
| Physical Android core journey | Not run: no Android phone was connected. Install the exact candidate and follow the tester task sheet. |
| Device recovery and compatible update | Host coverage passed; separate-installation restore, interruption and signed-update preservation still need physical evidence. No known-good pilot fallback or measured device recovery time exists. |
| Privacy, Thai and accessibility | Static permissions and existing host wording tests passed; candidate device network/log/privacy inspection and native human review are pending. |
| Signing custody | Local key/configuration created with private permissions; assign a human custodian and retain a secure off-machine recovery copy before distribution. |
| Private distribution/support | Name a coordinator/support contact, select private delivery and a restricted consented-feedback destination. No invitations or uploads have occurred. |
| Personal-data/production use | Not authorized by this candidate: sample data only, app lock absent, scholarly approval and production gates remain open. |

On any balance/duplicate/privacy/recovery defect, stop the affected trial and distribution. Preserve the source installation and records. Prefer a tested forward update; do not uninstall, clear data or downgrade over a newer schema. Replacement restores require the participant's specific confirmation and may lose changes after the backup.

## Authority and continuation

The user agreed to the small internal pilot and instructed: “Start implemeting this small plan.” This checkpoint records local implementation and validation, not production authorization, gate waivers or consent to send invitations. No approving identity or human review is invented. No gate is marked waived.

Next owner: maintainer prepares physical-device evidence; project owner names the signing custodian and feedback coordinator before recruitment. Follow [build guide](build-guide.md), [tester tasks](tester-guide.md) and [pilot plan](plan.md). Append subsequent dated candidate/device decisions; retain this candidate's hashes and results.

This checkpoint is local and uncommitted. No branch publication, PR or deployment was performed. It is not a closed release.
