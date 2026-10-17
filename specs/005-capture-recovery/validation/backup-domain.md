# T002 and T012 backup domain: evidence

**Recorded:** 2026-10-17
**Branch:** `005-backup-spike` (worktree `izakat-wt-005`, based on `6144d3a`)
**Scope:** host only, synthetic data only. Pure Dart domain code. No schema, migration, UI, ARB, port or `pubspec.yaml` change. No container is written to disk yet (T013).

## T002 streaming SHA-256

The shared implementation from 004 T009 (`apps/mobile/lib/core/crypto/sha256.dart`) was verified against the 005 T002 criteria without change. Its test lives at `test/core/sha256_test.dart`, not the `test/domain/sha256_test.dart` path named in the task.

| Criterion | Evidence (`flutter test test/core/sha256_test.dart`, 15/15) |
|---|---|
| NIST empty, `abc`, 448-bit, one million `a` | FIPS 180-4 group (also 896-bit) |
| Lengths 0–130 against committed digests from a trusted tool | 131 Python `hashlib` digests |
| Random chunk splits equal one-shot | 11 lengths × 25 random splits |
| Lengths above 2³² bits by arithmetic | 2²⁹, 2²⁹+1 and 2⁴⁰+3 byte length fields |
| No Flutter, IO or network import; comment says integrity and fingerprints only | Source-scan test |

## T012 container codec, manifest model and passphrase policy

Files under `apps/mobile/lib/features/recovery/domain/`:

- `backup_container.dart`
- `backup_manifest.dart`
- `passphrase_policy.dart`
- `recovery_outcomes.dart`

Test-first: both suites first failed to load because the domain files did not exist. Then:

| Suite | Result |
|---|---|
| `flutter test test/domain/backup_container_test.dart` | 50/50 passed |
| `flutter test test/domain/passphrase_policy_test.dart` | 19/19 passed |
| `flutter test` (full host suite) | 1130/1130 passed (baseline 1039 + 22 T007 + 69 T012) |
| `flutter analyze` | No issues found |
| `dart format --set-exit-if-changed lib test` | 0 changed |

Mutation check: removing the `x'` prefix rule made the passphrase suite fail.

| Criterion | Evidence |
|---|---|
| Header encode/decode against the data-model table | "encode writes every field at its offset, big-endian" checks every offset, including `kdf_iter` 600000 = `00 09 27 C0`. The decode round-trip and `decodeHeader` from the leading 80 bytes plus the file length also pass. |
| Reject bad magic, nonzero reserved bits, out-of-range `kdf_iter`, length mismatch and newer versions with distinct outcomes | 27 cases, one per `ContainerError`. The "every container error is covered" test proves full coverage. Typed errors map to outcomes: `notABackup`, `damaged`, `incompatibleNewer` and `incompatibleFormat`. Decode order is in [data-model.md](../data-model.md#backup-container). |
| Digest covers header and payload | The digest equals SHA-256(bytes 0–47 ‖ payload). A single bit flip at 13 positions in the header and payload is detected. Streaming in chunks equals one-shot, and a wrong payload length is refused. |
| Manifest rejects keys outside the allowlist and values that are an amount, name or note | Unknown keys (`account_name`, `note`, `amount`, `balance`, …) give `unknownKey`. Missing keys give `missingKey`. Amount, name or note text (`1250.00`, `Somchai Savings`, `กาแฟ`, …) is refused for every key, including inside the `policy_ids`/`record_counts` JSON. A newer format gives `incompatibleNewer`. The writer refuses values that the reader would reject. A source scan finds no amount, note, balance, OCR or category field. |
| Passphrase: 11 rejected, 12 accepted | Length group (also 128/129 and counting after canonicalisation) |
| ASCII and Thai accepted; emoji and Latin combining marks rejected | Allowed-character group. Also rejected: Cyrillic, CJK, tab, newline, no-break space, unassigned Thai U+0E3B/U+0E3E, U+0E5C and a lone surrogate. |
| U+0E4D U+0E32 canonicalised to U+0E33 | Both spellings derive identical key bytes |
| Confirmation mismatch rejected | `confirmationMismatch`. Every issue found is reported. |
| Key bytes are UTF-8 of the canonical form | Bytes and `hexKey` output compared with `utf8.encode` of the canonical text |
| Buffer zero-filled after use | After `dispose` the buffer seen by `use` is all zeros, and reuse throws |
| **T001 finding:** raw-key syntax rejected | `raw:` + 32/48/64, `x'`/`X'` + 64 hex + `'`, and any text with those prefixes is rejected, at creation and at restore. `Raw:`/`RAW:`, a leading space and `xx'` are accepted. |
| `PRAGMA kdf_iter` returns text | `parseKdfIterPragma('600000')` is 600000. Padded, fractional, negative, hex and oversized values give null. |

## Decisions

- **D-06 stays OPEN.** The proposal (≥12, printable ASCII plus space plus Thai, SARA AM) is implemented behind `passphrase_policy.dart` so that a later decision changes one file. The raw-key rejection is a safety rule outside D-06 and is recorded in [plan.md](../plan.md) and [data-model.md](../data-model.md).
- **Restore keying** applies only the safety rules (non-empty, no raw-key syntax), so a later D-06 change never makes an existing backup unopenable.
- **Truncated header with a correct magic** is `damaged`, not `notABackup` (plan V1 row amended), because ACC-07 requires truncation to read as damage.
- **Unknown flag bits, cipher, KDF, page size or version 0** are `incompatibleFormat`. **Nonzero reserved bytes, a bad header length or an out-of-range `kdf_iter`** are `damaged`.
- **`policy_ids`** is a plain JSON list of lowercase IDs that start with a letter (such as `provisional-2026.1`), with no import of 004 code. The V6 unknown-policy check belongs to the restore stager (T014).
