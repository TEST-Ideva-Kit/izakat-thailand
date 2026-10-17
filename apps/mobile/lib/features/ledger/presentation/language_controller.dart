import 'package:flutter/widgets.dart';

import '../application/ledger_service.dart';
import '../data/draft_repository.dart' show LocalSetting;

/// The user's display language choice.
enum AppLanguage {
  system(null, 'system'),
  english(Locale('en'), 'en'),
  thai(Locale('th'), 'th');

  const AppLanguage(this.locale, this.code);

  /// Null follows the device language (resolved to Thai or English).
  final Locale? locale;

  /// The stored setting value.
  final String code;
}

/// Holds the display language and keeps the choice in the
/// encrypted local settings while a dataset is open. Before a dataset
/// exists or while it is closed the choice lives in memory only; nothing is
/// written to unencrypted storage.
class LanguageController extends ChangeNotifier {
  LanguageController({required this._service});

  final LedgerService _service;
  AppLanguage _language = AppLanguage.system;
  bool _chosenThisRun = false;

  AppLanguage get language => _language;
  Locale? get locale => _language.locale;

  Future<void> select(AppLanguage language) async {
    _chosenThisRun = true;
    if (language != _language) {
      _language = language;
      notifyListeners();
    }
    await _persist();
  }

  /// Called when a dataset opens: saves a choice made before it opened,
  /// otherwise applies the saved one.
  Future<void> restore() async {
    if (_chosenThisRun) return _persist();
    try {
      final saved = await _service.readSetting(LocalSetting.language);
      final language = AppLanguage.values
          .where((l) => l.code == saved)
          .firstOrNull;
      if (language != null && language != _language && !_chosenThisRun) {
        _language = language;
        notifyListeners();
      }
    } on Object {
      // A preference read failure keeps the current language; not logged.
    }
  }

  Future<void> _persist() =>
      _service.writeSetting(LocalSetting.language, _language.code);
}
