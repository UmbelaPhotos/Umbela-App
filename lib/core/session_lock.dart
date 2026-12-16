import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'providers.dart';
import 'security/security_controller.dart';

/// With biometrics ON, locks (wiping the keys and closing the connection) when
/// the app leaves the foreground; the router then shows the unlock screen.
class SessionLock extends ConsumerStatefulWidget {
  const SessionLock({
    super.key,
    required this.child,
    required this.onLocked,
    this.timeout = Duration.zero,
  });

  final Widget child;
  final VoidCallback onLocked;

  /// How long the app may stay in background before locking.
  final Duration timeout;

  @override
  ConsumerState<SessionLock> createState() => _SessionLockState();
}

class _SessionLockState extends ConsumerState<SessionLock>
    with WidgetsBindingObserver {
  DateTime? _backgroundedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.hidden:
        _backgroundedAt ??= DateTime.now();
        if (widget.timeout == Duration.zero) _lock();
      case AppLifecycleState.resumed:
        final since = _backgroundedAt;
        _backgroundedAt = null;
        if (since != null &&
            DateTime.now().difference(since) >= widget.timeout) {
          _lock();
        }
      case AppLifecycleState.inactive:
      case AppLifecycleState.detached:
        break;
    }
  }

  void _lock() {
    if (!ref.read(unlockedProvider)) return;
    // Only users who chose biometrics get a lock; without it the app stays
    // open.
    if (ref.read(securityProvider).value?.biometric != true) return;
    ref.read(unlockedProvider.notifier).set(false);
    ref.read(securityProvider.notifier).wipeKeks();
    for (final p in ref.read(securityProvider).value?.profiles ?? const []) {
      ref.read(torProxyProvider).forgetOnion(p.pairing.onion);
    }
    if (!useMock) ref.read(connectClientProvider).close();
    widget.onLocked();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}
