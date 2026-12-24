import 'dart:async';

import 'package:flutter/material.dart';

import '../features/ledger/presentation/issue_text.dart';
import '../features/ledger/presentation/storage_view_model.dart';
import '../features/ledger/presentation/open_editors.dart';
import '../l10n/app_localizations.dart';
import '../platform/dataset_bootstrap.dart' show DatasetIdentity;
import '../platform/privacy_cover.dart';
import 'dependencies.dart';
import 'routes.dart';
import 'storage_lifecycle.dart';

/// Keys for tests and accessibility checks (non-financial).
abstract final class AppKeys {
  static const foregroundRetry = ValueKey<String>('app-foreground-retry');
  static const foregroundShowRecovery = ValueKey<String>(
    'app-foreground-show-recovery',
  );
}

ThemeData _theme() {
  const brandGreen = Color(0xFF53B175);
  const ink = Color(0xFF1C2B24);
  const mutedInk = Color(0xFF546158);
  const border = Color(0xFFD9E3DB);
  const field = Color(0xFFF0F4EF);
  final colors = ColorScheme.fromSeed(seedColor: brandGreen).copyWith(
    primary: const Color(0xFF235D42),
    onPrimary: Colors.white,
    primaryContainer: const Color(0xFFE2F3E7),
    onPrimaryContainer: const Color(0xFF153B27),
    inverseSurface: const Color(0xFF173B2D),
    onInverseSurface: const Color(0xFFF3FAF4),
    inversePrimary: const Color(0xFFB2E7BF),
    tertiaryContainer: const Color(0xFFF6EDDA),
    onTertiaryContainer: const Color(0xFF543D20),
    surface: const Color(0xFFFAFCF8),
    surfaceContainerLowest: Colors.white,
    onSurface: ink,
    onSurfaceVariant: mutedInk,
    outlineVariant: border,
  );
  final theme = ThemeData(colorScheme: colors);
  final type = theme.textTheme;
  final corners = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(14),
  );
  const fieldBorder = OutlineInputBorder(
    borderRadius: BorderRadius.all(Radius.circular(12)),
  );
  return theme.copyWith(
    scaffoldBackgroundColor: colors.surface,
    textTheme: type.copyWith(
      headlineLarge: type.headlineLarge?.copyWith(
        fontWeight: FontWeight.w700,
        letterSpacing: -0.7,
      ),
      headlineSmall: type.headlineSmall?.copyWith(fontWeight: FontWeight.w600),
      titleLarge: type.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      titleMedium: type.titleMedium?.copyWith(
        fontWeight: FontWeight.w600,
        letterSpacing: 0,
      ),
      labelLarge: type.labelLarge?.copyWith(fontWeight: FontWeight.w600),
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Color(0xFFFAFCF8),
      foregroundColor: ink,
      surfaceTintColor: Colors.transparent,
    ),
    cardTheme: CardThemeData(
      color: colors.surfaceContainerLowest,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: corners.copyWith(side: const BorderSide(color: border)),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(64, 52),
        shape: corners,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(64, 48),
        shape: corners,
      ),
    ),
    inputDecorationTheme: InputDecorationThemeData(
      filled: true,
      fillColor: field,
      border: fieldBorder,
      enabledBorder: fieldBorder.copyWith(
        borderSide: BorderSide(color: colors.outline),
      ),
    ),
    chipTheme: theme.chipTheme.copyWith(
      backgroundColor: colors.surfaceContainerLowest,
      selectedColor: colors.primaryContainer,
      side: const BorderSide(color: border),
    ),
    dividerTheme: const DividerThemeData(color: border),
  );
}

/// The app root: localization, theme, routes and the privacy cover wired to
/// the storage lifecycle. No login, analytics, network or policy step.
class JaiZakatApp extends StatefulWidget {
  const JaiZakatApp({super.key, required this.dependencies});

  final AppDependencies dependencies;

  @override
  State<JaiZakatApp> createState() => _JaiZakatAppState();
}

class _JaiZakatAppState extends State<JaiZakatApp> with WidgetsBindingObserver {
  final GlobalKey<NavigatorState> _navigator = GlobalKey<NavigatorState>();
  late final StorageViewModel _storage = StorageViewModel(_lifecycle);
  late final AppRouter _router = AppRouter(
    storage: _storage,
    language: widget.dependencies.language,
    service: widget.dependencies.service,
    clock: widget.dependencies.clock,
    editors: widget.dependencies.editors,
    planning: widget.dependencies.planning,
    capture: widget.dependencies.capture,
    automaticSlipImport: widget.dependencies.automaticSlipImport,
    imageSource: widget.dependencies.imageSource,
    camera: widget.dependencies.camera,
    backup: widget.dependencies.backup,
    restore: widget.dependencies.restore,
    outbox: widget.dependencies.outbox,
    delivery: widget.dependencies.delivery,
    documentImport: widget.dependencies.documentImport,
    reports: widget.dependencies.reports,
  );
  bool _sessionOpen = false;

  /// Editors closed with the session, reopened when it opens again.
  List<EditorTarget> _reopen = const [];

  /// The dataset [_reopen] belongs to, and the one currently open.
  DatasetIdentity? _reopenFor;
  DatasetIdentity? _openIdentity;

  /// A session was open when the app went to the background.
  bool _openWhenBackgrounded = false;

  /// The user chose to see recovery options after a failed reopen.
  bool _showRecovery = false;

  /// The next foreground pass is the user's explicit retry, which also
  /// clears a failure found while the dataset was open.
  bool _userRetry = false;

  StorageLifecycle get _lifecycle => widget.dependencies.lifecycle;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _lifecycle.addListener(_onStorageChanged);
    _storage.start();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.dependencies.automaticSlipImport?.pause();
    _lifecycle.removeListener(_onStorageChanged);
    _storage.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _resumeSlipImport();
    } else {
      widget.dependencies.automaticSlipImport?.pause();
    }
  }

  void _resumeSlipImport() {
    final scanner = widget.dependencies.automaticSlipImport;
    final identity = _lifecycle.status.identity;
    final lifecycle = WidgetsBinding.instance.lifecycleState;
    if (scanner != null &&
        _sessionOpen &&
        identity != null &&
        (lifecycle == null || lifecycle == AppLifecycleState.resumed)) {
      unawaited(scanner.resume(identity));
    }
  }

  void _onStorageChanged() {
    final open = _lifecycle.session != null;
    if (open == _sessionOpen) return;
    _sessionOpen = open;
    if (open) {
      widget.dependencies.language.restore();
      final identity = _lifecycle.status.identity;
      // Editors reopen only on the dataset they were saved in (never after
      // a deletion, reset or another dataset generation).
      final reopen = identity != null && identity == _reopenFor
          ? _reopen
          : const <EditorTarget>[];
      _reopen = const [];
      _reopenFor = null;
      _openIdentity = identity;
      _resumeSlipImport();
      if (reopen.isNotEmpty) {
        // Back to the work in progress, on its saved draft.
        WidgetsBinding.instance.addPostFrameCallback((_) {
          for (final target in reopen) {
            _navigator.currentState?.pushNamed(
              target.route,
              arguments: target.draftId,
            );
          }
        });
      }
    } else {
      widget.dependencies.automaticSlipImport?.pause();
      _reopen = widget.dependencies.editors.targets;
      _reopenFor = _openIdentity;
      // Drop every route that may hold views of the closed session.
      _navigator.currentState?.popUntil((route) => route.isFirst);
    }
  }

  Future<void> _onBackground() async {
    if (_lifecycle.session != null) _openWhenBackgrounded = true;
    // Save work in progress while the dataset is still open.
    await widget.dependencies.editors.flushAll();
    await _lifecycle.background();
  }

  /// Re-checks the key and reopens. If a session was open before the app
  /// went to the background and cannot be reopened, this throws so the
  /// privacy cover keeps content concealed and shows the failure view; the
  /// user then retries or explicitly asks for the recovery screen. Screens
  /// that never had a session (welcome, unavailable) are shown again
  /// directly: they hold no ledger content.
  Future<void> _onForeground() async {
    final retry = _userRetry;
    _userRetry = false;
    final status = await (retry
        ? _lifecycle.retryAfterFailure()
        : _lifecycle.foreground());
    if (status.phase != StoragePhase.open &&
        _openWhenBackgrounded &&
        !_showRecovery) {
      throw const _ReopenFailed();
    }
    _openWhenBackgrounded = false;
    _showRecovery = false;
  }

  void _revealRecovery(BuildContext context) {
    _showRecovery = true;
    PrivacyCover.retryForeground(context);
  }

  void _retryForeground(BuildContext context) {
    _userRetry = true;
    PrivacyCover.retryForeground(context);
  }

  @override
  Widget build(BuildContext context) {
    final language = widget.dependencies.language;
    return ListenableBuilder(
      listenable: language,
      builder: (context, _) => MaterialApp(
        navigatorKey: _navigator,
        onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
        theme: _theme(),
        locale: language.locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        initialRoute: AppRoutes.home,
        onGenerateRoute: _router.onGenerateRoute,
        builder: (context, child) => PrivacyCover(
          onBackground: _onBackground,
          onForeground: _onForeground,
          cover: const PrivacyCoverView(),
          failure: ListenableBuilder(
            listenable: _storage,
            builder: (context, _) => ForegroundFailureView(
              storage: _storage,
              onRetry: _retryForeground,
              onShowRecovery: _revealRecovery,
            ),
          ),
          child: _withSlipStatus(context, child ?? const SizedBox.shrink()),
        ),
      ),
    );
  }

  Widget _withSlipStatus(BuildContext context, Widget child) {
    final scanner = widget.dependencies.automaticSlipImport;
    if (scanner == null) return child;
    final l10n = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: scanner,
      child: child,
      builder: (context, child) {
        final reading = scanner.remaining > 0;
        final prompt = !scanner.automatic && scanner.discovered > 0;
        if (!reading && !prompt) return child!;
        return Column(
          children: [
            Material(
              color: Theme.of(context).colorScheme.secondaryContainer,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: reading
                      ? Semantics(
                          liveRegion: true,
                          child: Text(l10n.slipReadingCount(scanner.remaining)),
                        )
                      : Column(
                          children: [
                            Text(l10n.slipScanPrompt),
                            Wrap(
                              children: [
                                TextButton(
                                  onPressed: () => scanner.scan(force: true),
                                  child: Text(l10n.slipScanNow),
                                ),
                                TextButton(
                                  onPressed: scanner.dismissPrompt,
                                  child: Text(l10n.slipNotNow),
                                ),
                              ],
                            ),
                          ],
                        ),
                ),
              ),
            ),
            Expanded(child: child!),
          ],
        );
      },
    );
  }
}

final class _ReopenFailed implements Exception {
  const _ReopenFailed();
}

/// Opaque cover shown while the app is not in the foreground. Shows only
/// the product name; never content.
class PrivacyCoverView extends StatelessWidget {
  const PrivacyCoverView({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surface,
      child: Semantics(
        label: l10n.privacyCoverLabel,
        child: Center(
          child: ExcludeSemantics(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, size: 48, color: scheme.primary),
                const SizedBox(height: 12),
                Text(
                  l10n.appTitle,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown by the privacy cover after a failed reopen. Content stays hidden;
/// the user retries or opens the recovery screen, which shows no balances.
class ForegroundFailureView extends StatelessWidget {
  const ForegroundFailureView({
    super.key,
    required this.storage,
    required this.onRetry,
    required this.onShowRecovery,
  });

  final StorageViewModel storage;
  final void Function(BuildContext context) onRetry;
  final void Function(BuildContext context) onShowRecovery;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final status = storage.status;
    final unavailable =
        status.phase == StoragePhase.unavailable ||
        status.phase == StoragePhase.deletionPending;
    return Material(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const ExcludeSemantics(child: Icon(Icons.lock_outline, size: 48)),
              const SizedBox(height: 12),
              Semantics(
                header: true,
                child: Text(
                  l10n.foregroundFailedTitle,
                  style: Theme.of(context).textTheme.headlineSmall,
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 12),
              Text(l10n.foregroundFailedBody, textAlign: TextAlign.center),
              if (unavailable) ...[
                const SizedBox(height: 12),
                Text(
                  status.phase == StoragePhase.deletionPending
                      ? l10n.deletionPendingBody
                      : unavailableReasonText(l10n, status),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(l10n.unavailablePreserved, textAlign: TextAlign.center),
              ],
              const SizedBox(height: 16),
              FilledButton(
                key: AppKeys.foregroundRetry,
                onPressed: () => onRetry(context),
                child: Text(l10n.retryAction),
              ),
              if (unavailable) ...[
                const SizedBox(height: 12),
                OutlinedButton(
                  key: AppKeys.foregroundShowRecovery,
                  onPressed: () => onShowRecovery(context),
                  child: Text(l10n.showRecoveryAction),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Shown when the composition root itself could not be built (the private
/// storage directory could not be resolved). Creates and deletes nothing.
class StartupFailureApp extends StatelessWidget {
  const StartupFailureApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    onGenerateTitle: (context) => AppLocalizations.of(context).appTitle,
    theme: _theme(),
    supportedLocales: AppLocalizations.supportedLocales,
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: Builder(
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          appBar: AppBar(title: Text(l10n.appTitle)),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.startupFailedBody, textAlign: TextAlign.center),
            ),
          ),
        );
      },
    ),
  );
}
