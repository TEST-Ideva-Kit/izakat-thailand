// Import and export resolution for the scope guards (004 T024 round 2).
// One copy, shared by test/release_scope_test.dart (rule 5: planning
// presentation is imported only by routes.dart) and
// test/zakat/policy_test.dart (G7: the allowlist of imports into
// lib/features/zakat/). Matching URI text missed feature-relative forms
// such as `../../zakat/presentation/…`; every directive is therefore
// resolved to a repository path before it is checked.
import 'package:path/path.dart' as p;

/// An `import`, `export` or `part` directive (from a line start to its
/// `;`, possibly over several lines). Lines starting with `//` are not
/// directives.
final RegExp dartDirective = RegExp(
  r'^[ \t]*(import|export|part)\b([^;]*);',
  multiLine: true,
);

final RegExp _uriLiteral = RegExp(r"""(['"])(.*?)\1""");

/// One URI of a directive in a Dart file under lib/: [keyword] (`import`,
/// `export` or `part`), [target] (the resolved path such as
/// `lib/features/zakat/presentation/planning_text.dart`, or null for
/// `dart:` and other packages) and [combinators] (the whitespace-collapsed
/// text after the last URI, such as `show knownPolicies`).
typedef DartDirective = ({String keyword, String? target, String combinators});

/// The text a guard reports for [directive]: keyword, target and any
/// combinators, e.g. `import lib/features/zakat/data/x.dart show y`.
String describeDirective(DartDirective directive) => [
  directive.keyword,
  directive.target ?? '',
  if (directive.combinators.isNotEmpty) directive.combinators,
].join(' ');

/// [uri] of a directive in the file at [path] (a `lib/…` path) resolved to
/// a repository path: `package:mobile/` maps to lib/, relative URIs are
/// resolved against the file's directory, `dart:` and other packages give
/// null. Percent-escapes are decoded.
String? resolveDartUri(String path, String uri) {
  final decoded = Uri.decodeFull(uri);
  if (decoded.startsWith('package:mobile/')) {
    return p.posix.normalize(
      'lib/${decoded.substring('package:mobile/'.length)}',
    );
  }
  if (decoded.contains(':')) return null;
  return p.posix.normalize(p.posix.join(p.posix.dirname(path), decoded));
}

/// Every URI of every directive in [code], the content of the file at
/// [path]; a conditional import yields one entry per URI.
List<DartDirective> dartDirectives(String path, String code) => [
  for (final match in dartDirective.allMatches(code))
    if (_uriLiteral.allMatches(match.group(2)!).toList() case final uris)
      for (final uri in uris)
        (
          keyword: match.group(1)!,
          target: resolveDartUri(path, uri.group(2)!),
          combinators: match
              .group(2)!
              .substring(uris.last.end)
              .trim()
              .replaceAll(RegExp(r'\s+'), ' '),
        ),
];
