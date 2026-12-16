import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/background/keep_alive.dart';
import '../core/backup/backup_controller.dart';
import '../core/providers.dart' show torWarmupProvider;
import '../core/session_lock.dart';
import '../core/widgets/activity_bar.dart';
import 'router.dart';
import 'theme/app_theme.dart';

class UmbelaApp extends ConsumerWidget {
  const UmbelaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    // Keeps phone backup alive for the whole app session.
    ref.listen(backupProvider, (_, _) {});
    ref.watch(keepAliveControllerProvider);
    ref.watch(torWarmupProvider);
    return MaterialApp.router(
      title: 'Umbela',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
      // Locking makes the router redirect to /login.
      builder: (context, child) => SessionLock(
        onLocked: () {},
        child: ActivityBar(child: child ?? const SizedBox()),
      ),
    );
  }
}
