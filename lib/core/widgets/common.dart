import 'dart:io' show File;
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_icons.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../network/tor_proxy_service.dart';
import '../providers.dart';
import '../security/profile.dart';
import '../security/security_controller.dart';
import 'security_sheet.dart';

/// White card with a very soft lilac border and a purple-tinted shadow.
class UmbelaCard extends StatelessWidget {
  const UmbelaCard({
    super.key,
    required this.child,
    this.radius = AppRadius.r20,
    this.padding,
    this.onTap,
  });

  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final shape = BorderRadius.circular(radius);
    // The shadow goes outside: inside the Material it would be cut to its box.
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: shape,
        boxShadow: const [
          BoxShadow(
            color: AppColors.shadow,
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: shape,
          side: const BorderSide(color: AppColors.cardBorder),
        ),
        child: InkWell(
          customBorder: RoundedRectangleBorder(borderRadius: shape),
          onTap: onTap,
          child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
        ),
      ),
    );
  }
}

class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.ghost = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool ghost;

  @override
  Widget build(BuildContext context) {
    final fg = ghost ? AppColors.deep : Colors.white;
    return Opacity(
      opacity: onPressed == null ? 0.5 : 1,
      child: SizedBox(
        width: double.infinity,
        height: 50,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: ghost ? Colors.transparent : AppColors.deep,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: ghost ? Border.all(color: AppColors.floral) : null,
            boxShadow: ghost
                ? null
                : const [
                    BoxShadow(
                      color: Color(0x4D48186E),
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              onTap: onPressed,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (icon != null) ...[
                    Icon(icon, size: 18, color: fg),
                    const SizedBox(width: 8),
                  ],
                  Flexible(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: fg,
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Only green on screen: a discreet "connected through Tor" dot.
class TorStatusDot extends ConsumerWidget {
  const TorStatusDot({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(torStatusProvider).value ?? TorStatus.disconnected;
    final color = switch (status) {
      TorStatus.connected => AppColors.torOnline,
      TorStatus.connecting => AppColors.floral,
      TorStatus.disconnected => AppColors.stem.withValues(alpha: 0.4),
    };
    return Container(
      key: const ValueKey('tor-dot'),
      width: 10,
      height: 10,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
      ),
    );
  }
}

/// A profile's circle: its colour, or its picture when it has one.
class ProfileCircle extends StatelessWidget {
  const ProfileCircle({super.key, required this.profile, this.size = 40});

  final Profile profile;
  final double size;

  @override
  Widget build(BuildContext context) {
    final path = profile.imagePath;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: profile.color.color,
        image: path == null
            ? null
            : DecorationImage(image: FileImage(File(path)), fit: BoxFit.cover),
      ),
    );
  }
}

/// Header button for the active profile. While Tor or the server are still
/// connecting it breathes and a ring spins around it, so the user knows the
/// network is loading. Tapping opens the profile / security sheet.
class _ProfileButton extends ConsumerStatefulWidget {
  const _ProfileButton();

  @override
  ConsumerState<_ProfileButton> createState() => _ProfileButtonState();
}

class _ProfileButtonState extends ConsumerState<_ProfileButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  );

  bool _isConnecting() =>
      ref.read(torStatusProvider).value != TorStatus.connected ||
      !ref.read(serverReachableProvider);

  void _sync(bool connecting) {
    if (connecting && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!connecting && _ctrl.isAnimating) {
      _ctrl.animateTo(1).whenComplete(() {
        if (mounted) _ctrl.value = 0;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _sync(_isConnecting());
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(torStatusProvider, (_, _) => _sync(_isConnecting()));
    ref.listen(serverReachableProvider, (_, _) => _sync(_isConnecting()));
    final status = ref.watch(torStatusProvider).value;
    final reachable = ref.watch(serverReachableProvider);
    final connecting = status != TorStatus.connected || !reachable;
    final profile = ref.watch(securityProvider).value?.active;
    return GestureDetector(
      key: const ValueKey('settings'),
      behavior: HitTestBehavior.opaque,
      onTap: () => showSecuritySheet(context),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final pulse = connecting ? (math.sin(t * 2 * math.pi) + 1) / 2 : 0.0;
          return SizedBox(
            width: 42,
            height: 42,
            child: Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                if (connecting)
                  Transform.rotate(
                    angle: t * 2 * math.pi,
                    child: SizedBox(
                      width: 46,
                      height: 46,
                      child: CustomPaint(painter: _HeaderRingPainter()),
                    ),
                  ),
                Transform.scale(
                  scale: 1 + 0.06 * pulse,
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.floral.withValues(
                            alpha: connecting ? 0.25 + 0.35 * pulse : 0.3,
                          ),
                          blurRadius: connecting ? 12 : 6,
                          spreadRadius: connecting ? 1 + 2 * pulse : 0,
                        ),
                      ],
                    ),
                    child: profile == null
                        ? const SizedBox(width: 34, height: 34)
                        : ProfileCircle(profile: profile, size: 34),
                  ),
                ),
                const Positioned(right: 2, bottom: 2, child: TorStatusDot()),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _HeaderRingPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        colors: [AppColors.floral.withValues(alpha: 0), AppColors.floral],
      ).createShader(rect);
    canvas.drawArc(rect.deflate(1), 0, math.pi * 1.5, false, paint);
  }

  @override
  bool shouldRepaint(_HeaderRingPainter old) => false;
}

/// Pill search + the active profile's circle (with the Tor dot).
class AppHeader extends StatelessWidget {
  const AppHeader({super.key, this.translucent = false});

  /// Floats over the map on the Places tab.
  final bool translucent;

  @override
  Widget build(BuildContext context) {
    final bg = translucent
        ? Colors.white.withValues(alpha: 0.78)
        : AppColors.inputBg;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              key: const ValueKey('search-bar'),
              behavior: HitTestBehavior.opaque,
              onTap: () => context.push('/search'),
              child: Container(
                height: 42,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: bg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: const Row(
                  children: [
                    Icon(AppIcons.search, size: 18, color: AppColors.stem),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Search people, places or dates...',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, color: AppColors.stem),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          const _ProfileButton(),
        ],
      ),
    );
  }
}

/// Round back button on lavender-blue.
class RoundBackButton extends StatelessWidget {
  const RoundBackButton({super.key});

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.inputBg,
    shape: const CircleBorder(),
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: () => context.pop(),
      child: const SizedBox(
        width: 38,
        height: 38,
        child: Icon(AppIcons.arrowLeft, size: 20, color: AppColors.deep),
      ),
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key, this.icon});
  final String text;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      if (icon != null) ...[
        Icon(icon, size: 15, color: AppColors.stem),
        const SizedBox(width: 6),
      ],
      Text(
        text,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w700,
          color: AppColors.stem,
        ),
      ),
    ],
  );
}

/// Pull-down-to-reload for any scrollable that always accepts the drag (give
/// it `AlwaysScrollableScrollPhysics`, or use [ErrorView]).
class PullRefresh extends StatelessWidget {
  const PullRefresh({super.key, required this.onRefresh, required this.child});

  final Future<void> Function() onRefresh;
  final Widget child;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
    color: AppColors.deep,
    backgroundColor: Colors.white,
    onRefresh: onRefresh,
    child: child,
  );
}

/// Full-area error that can still be pulled down to retry.
class ErrorView extends StatelessWidget {
  const ErrorView({super.key, required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return PullRefresh(
      onRefresh: onRetry,
      child: LayoutBuilder(
        builder: (context, c) => ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: c.maxHeight,
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 32),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Could not load',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Pull down to retry.',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 13, color: AppColors.stem),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        '$error',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.stem,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Syncs, reloads a [FutureProvider] and waits for the result, swallowing the
/// errors (the screen shows what there is).
Future<void> reloadProvider<T>(
  WidgetRef ref,
  FutureProvider<T> provider,
) async {
  try {
    await (await ref.read(libraryProvider.future))?.sync();
  } catch (_) {}
  if (!ref.context.mounted) return;
  ref.invalidate(provider);
  try {
    await ref.read(provider.future);
  } catch (_) {}
}
