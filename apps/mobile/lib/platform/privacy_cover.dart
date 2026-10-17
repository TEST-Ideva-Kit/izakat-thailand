import 'dart:async';

import 'package:flutter/widgets.dart';

/// Lifecycle work run around the privacy cover. Callbacks report their own
/// failures through app state (for example an unavailable dataset). A thrown
/// error is never logged (no content can leak) and keeps content concealed:
/// see [PrivacyCover].
typedef PrivacyLifecycleCallback = Future<void> Function();

/// Obscures financial content whenever the app is not in the foreground.
///
/// * `inactive`, `hidden` or `paused`: the cover is shown in the same frame
///   and new submissions are refused ([PrivacyCover.allowsSubmission]).
/// * `hidden` or `paused` (backgrounded): [onBackground] runs once. It should
///   settle or roll back the active transaction, close the database and drop
///   view/key references (see `DatasetBootstrap.close`).
/// * `resumed` after backgrounding: [onForeground] runs after [onBackground]
///   finished (recheck key availability, reload committed data). The cover
///   is removed only after that foreground pass succeeds, so stale content
///   is never revealed.
/// * If [onForeground] throws (and whatever [onBackground] did), content
///   stays concealed and [failure] is shown instead of [cover]. The next
///   `resumed` event, or [PrivacyCover.retryForeground], runs the foreground
///   pass again.
///
/// The child stays mounted but offstage, so encrypted in-app drafts keep
/// their state. Native layers cover OS snapshots before Flutter can paint:
/// `FLAG_SECURE` on Android (MainActivity) and a cover view on iOS
/// (AppDelegate). This widget is not a promise of heap zeroization.
class PrivacyCover extends StatefulWidget {
  const PrivacyCover({
    super.key,
    required this.child,
    this.onBackground,
    this.onForeground,
    this.cover = const ColoredBox(color: Color(0xFFFFFFFF)),
    this.failure,
  });

  final Widget child;
  final PrivacyLifecycleCallback? onBackground;
  final PrivacyLifecycleCallback? onForeground;

  /// Opaque replacement shown while concealed. Must not show content.
  final Widget cover;

  /// Shown instead of [cover] after a failed foreground pass (for example
  /// an unavailable-dataset view with a retry action). Must not show
  /// content. Defaults to [cover].
  final Widget? failure;

  /// Runs the foreground pass again after a failure (for a retry button in
  /// [failure]). Does nothing otherwise.
  static void retryForeground(BuildContext context) =>
      context.getInheritedWidgetOfExactType<_PrivacyScope>()?.retry();

  /// Key of the cover, for tests and diagnostics (non-financial).
  static const Key coverKey = ValueKey<String>('privacy-cover');

  /// False while concealed; forms must not submit commands then.
  static bool allowsSubmission(BuildContext context) =>
      !(context
              .dependOnInheritedWidgetOfExactType<_PrivacyScope>()
              ?.concealed ??
          false);

  @override
  State<PrivacyCover> createState() => _PrivacyCoverState();
}

class _PrivacyCoverState extends State<PrivacyCover>
    with WidgetsBindingObserver {
  bool _concealed = false;
  bool _backgrounded = false;
  bool _foregroundFailed = false;
  bool _foregroundRunning = false;
  Future<void> _pending = Future<void>.value();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    final state = WidgetsBinding.instance.lifecycleState;
    _concealed = state != null && state != AppLifecycleState.resumed;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.resumed:
        _reveal();
      case AppLifecycleState.inactive:
        _conceal();
      case AppLifecycleState.hidden:
      case AppLifecycleState.paused:
      case AppLifecycleState.detached:
        _conceal();
        if (!_backgrounded) {
          _backgrounded = true;
          _enqueue(widget.onBackground);
        }
    }
  }

  void _conceal() {
    if (!_concealed) setState(() => _concealed = true);
  }

  void _reveal() {
    if (_backgrounded || _foregroundFailed) {
      _runForeground();
    } else if (!_foregroundRunning) {
      _revealIfResumed();
    }
  }

  /// One foreground pass; the cover is removed only if it succeeds.
  void _runForeground() {
    if (_foregroundRunning) return;
    _backgrounded = false;
    _foregroundRunning = true;
    _enqueue(widget.onForeground).then((succeeded) {
      _foregroundRunning = false;
      if (!mounted) return;
      // Backgrounded again while this pass ran: its result is stale. If the
      // app is already back in the foreground, run a fresh pass now (the
      // resume that arrived during this pass was absorbed by it).
      if (_backgrounded) {
        if (WidgetsBinding.instance.lifecycleState ==
            AppLifecycleState.resumed) {
          _runForeground();
        }
        return;
      }
      if (!succeeded) {
        setState(() => _foregroundFailed = true);
        return;
      }
      if (_foregroundFailed) setState(() => _foregroundFailed = false);
      _revealIfResumed();
    });
  }

  void _retry() {
    if (_foregroundFailed &&
        WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed) {
      _runForeground();
    }
  }

  void _revealIfResumed() {
    if (!mounted ||
        !_concealed ||
        _backgrounded ||
        _foregroundFailed ||
        WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
      return;
    }
    setState(() => _concealed = false);
  }

  /// Serializes lifecycle work so foreground work never overtakes the
  /// background close it depends on. Completes with whether [callback]
  /// succeeded (no callback counts as success).
  Future<bool> _enqueue(PrivacyLifecycleCallback? callback) {
    if (callback == null) return _pending.then((_) => true);
    final result = _pending.then((_) async {
      try {
        await callback();
        return true;
      } on Object {
        // Never logged: see PrivacyLifecycleCallback.
        return false;
      }
    });
    _pending = result;
    return result;
  }

  @override
  Widget build(BuildContext context) {
    return _PrivacyScope(
      concealed: _concealed,
      retry: _retry,
      child: Stack(
        textDirection: TextDirection.ltr,
        fit: StackFit.expand,
        children: [
          Offstage(
            offstage: _concealed,
            child: ExcludeSemantics(excluding: _concealed, child: widget.child),
          ),
          if (_concealed)
            KeyedSubtree(
              key: PrivacyCover.coverKey,
              child: _foregroundFailed
                  ? (widget.failure ?? widget.cover)
                  : widget.cover,
            ),
        ],
      ),
    );
  }
}

class _PrivacyScope extends InheritedWidget {
  const _PrivacyScope({
    required this.concealed,
    required this.retry,
    required super.child,
  });

  final bool concealed;
  final VoidCallback retry;

  @override
  bool updateShouldNotify(_PrivacyScope oldWidget) =>
      concealed != oldWidget.concealed;
}
