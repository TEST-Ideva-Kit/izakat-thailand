import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'app/app.dart';
import 'app/dependencies.dart';
import 'app/third_party_notices.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerThirdPartyNotices();
  if (!kDebugMode) {
    // Error details and messages can carry record content. Release and
    // profile builds drop them instead of printing them to the device log;
    // there is no remote crash collection.
    FlutterError.onError = (_) {};
    PlatformDispatcher.instance.onError = (_, _) => true;
  }
  final AppDependencies dependencies;
  try {
    dependencies = await AppDependencies.production();
  } on Object {
    runApp(const StartupFailureApp());
    return;
  }
  runApp(JaiZakatApp(dependencies: dependencies));
}
