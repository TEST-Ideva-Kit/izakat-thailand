/// The app-private backup outbox (005 data-model "Directory layout"):
/// `izakat_dataset/outbox/` holds verified `.izkbak` containers, at most
/// [maxVerifiedBackups]. Work files (`*.part`, their SQLite journals) and
/// `outbox/tmp/` are transient and removed by [OutboxStore.sweep] at launch.
///
/// Only a container that passed restore validation gets a final name, so a
/// listed entry is always a verified backup. Names hold a UTC creation
/// minute and nothing else; paths are never taken from outside input.
library;

import 'dart:io';

import 'package:path/path.dart' as p;

import '../../../platform/dataset_bootstrap.dart';

/// Retention limit (plan step 6). A 4th backup needs explicit confirmation.
const int maxVerifiedBackups = 3;

/// Extension of a verified container.
const String backupFileExtension = '.izkbak';

/// Suffix of every work file; never listed, always swept.
const String partFileSuffix = '.part';

final RegExp _verifiedName = RegExp(
  r'^izakat-backup-([0-9]{8}-[0-9]{4})(?:-([2-9]|[1-9][0-9]))?\.izkbak$',
);

/// One verified container in the outbox.
final class OutboxEntry {
  const OutboxEntry(this.name, this.length);

  /// A plain file name (no path).
  final String name;
  final int length;

  @override
  String toString() => 'OutboxEntry($name)';
}

class OutboxStore {
  OutboxStore(this._datasetDirectory);

  final String _datasetDirectory;

  /// `izakat_dataset/outbox`.
  String get path =>
      p.join(_datasetDirectory, IoDatasetFileSystem.outboxDirectoryName);

  /// `izakat_dataset/outbox/tmp`: the delivery adapter's transient hand-off
  /// file (T029), deleted when the share sheet returns and swept at launch.
  String get tmpPath => p.join(path, 'tmp');

  /// Whether [name] is the name of a verified container.
  static bool isVerifiedName(String name) => _verifiedName.hasMatch(name);

  /// Verified containers, oldest first. Work files are never listed.
  Future<List<OutboxEntry>> list() async {
    final entries = <OutboxEntry>[];
    try {
      await for (final entity in Directory(path).list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (entity is File && isVerifiedName(name)) {
          entries.add(OutboxEntry(name, await entity.length()));
        }
      }
    } on PathNotFoundException {
      return const [];
    }
    entries.sort((a, b) => _order(a.name).compareTo(_order(b.name)));
    return entries;
  }

  /// The container file for a listed [name]. Throws for any other name.
  File fileFor(String name) {
    if (!isVerifiedName(name)) throw ArgumentError.value(name, 'name');
    return File(p.join(path, name));
  }

  /// Creates the outbox and returns the path of a new work file for
  /// [id] (32 lowercase hex) and [kind] (`payload` or `izkbak`).
  Future<String> workFile(String id, String kind) async {
    if (!DatasetMarker.isValidDatasetId(id) ||
        (kind != 'payload' && kind != 'izkbak')) {
      throw ArgumentError('invalid work file');
    }
    await Directory(path).create(recursive: true);
    return p.join(path, '$id.$kind$partFileSuffix');
  }

  /// Gives a verified work file its final name, by atomic rename in the same
  /// directory. The name holds the UTC creation minute, plus a sequence
  /// number when that minute is taken.
  Future<String> finalize(String workPath, DateTime createdAtUtc) async {
    if (p.dirname(workPath) != path || !workPath.endsWith(partFileSuffix)) {
      throw ArgumentError('not an outbox work file');
    }
    final utc = createdAtUtc.toUtc();
    String two(int v) => v.toString().padLeft(2, '0');
    final stamp =
        '${utc.year.toString().padLeft(4, '0')}${two(utc.month)}'
        '${two(utc.day)}-${two(utc.hour)}${two(utc.minute)}';
    for (var sequence = 1; sequence < 100; sequence++) {
      final name = sequence == 1
          ? 'izakat-backup-$stamp$backupFileExtension'
          : 'izakat-backup-$stamp-$sequence$backupFileExtension';
      final target = p.join(path, name);
      if (await FileSystemEntity.type(target, followLinks: false) ==
          FileSystemEntityType.notFound) {
        await File(workPath).rename(target);
        return name;
      }
    }
    throw const FileSystemException('no free outbox name');
  }

  /// Removes one verified container.
  Future<void> remove(String name) async {
    try {
      await fileFor(name).delete();
    } on PathNotFoundException {
      return;
    }
  }

  /// Removes every work file and `tmp/`, keeping verified containers only.
  Future<void> sweep() async {
    try {
      await for (final entity in Directory(path).list(followLinks: false)) {
        final name = p.basename(entity.path);
        if (entity is File && isVerifiedName(name)) continue;
        await _deleteEntity(entity);
      }
    } on PathNotFoundException {
      return;
    }
  }

  /// Deletes a work file and the SQLite sidecars it may have left.
  static Future<void> deleteWorkFile(String workPath) async {
    for (final suffix in ['', ...IoDatasetFileSystem.sidecarSuffixes]) {
      try {
        await File('$workPath$suffix').delete();
      } on PathNotFoundException {
        continue;
      }
    }
  }

  static (String, int) _order(String name) {
    final match = _verifiedName.firstMatch(name)!;
    return (match.group(1)!, int.parse(match.group(2) ?? '1'));
  }
}

extension on (String, int) {
  int compareTo((String, int) other) {
    final byStamp = $1.compareTo(other.$1);
    return byStamp != 0 ? byStamp : $2.compareTo(other.$2);
  }
}

/// Deletes a file, link or directory tree without following links.
Future<void> _deleteEntity(FileSystemEntity entity) async {
  try {
    if (entity is Directory) {
      await entity.delete(recursive: true);
    } else {
      await entity.delete();
    }
  } on PathNotFoundException {
    return;
  }
}
