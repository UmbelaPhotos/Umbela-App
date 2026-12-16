import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_icons.dart';
import '../activity.dart';

/// A purple bar over every screen while something takes a while behind it.
class ActivityBar extends ConsumerStatefulWidget {
  const ActivityBar({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ActivityBar> createState() => _ActivityBarState();
}

class _ActivityBarState extends ConsumerState<ActivityBar> {
  /// What ends sooner than this is not worth showing.
  static const _delay = Duration(milliseconds: 400);

  /// One model follows another: the bar stays in between.
  static const _linger = Duration(milliseconds: 600);

  Timer? _show, _hide;
  bool _visible = false;
  Activity _activity = Activity.sync;
  double? _progress;
  String? _name;

  @override
  void initState() {
    super.initState();
    ref.listenManual(activityProvider, (_, running) => _update(running));
  }

  @override
  void dispose() {
    _show?.cancel();
    _hide?.cancel();
    super.dispose();
  }

  void _update(Map<Activity, Running> running) {
    if (running.isEmpty) {
      _show?.cancel();
      _show = null;
      if (!_visible) return;
      _hide ??= Timer(_linger, () {
        _hide = null;
        setState(() => _visible = false);
      });
      return;
    }
    _hide?.cancel();
    _hide = null;
    // A download says more than what runs beside it, and an analysis the user
    // asked for more than a sync.
    final activity = const [
      Activity.model,
      Activity.analyze,
      Activity.sync,
    ].firstWhere(running.containsKey);
    setState(() {
      _activity = activity;
      _progress = running[activity]?.progress;
      _name = running[activity]?.name;
    });
    if (_visible) return;
    _show ??= Timer(_delay, () {
      _show = null;
      setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    return TweenAnimationBuilder<double>(
      tween: Tween(end: _visible ? 1 : 0),
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOutCubic,
      child: widget.child,
      builder: (context, t, child) {
        final light = t > 0.5;
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: light ? Brightness.light : Brightness.dark,
            statusBarBrightness: light ? Brightness.dark : Brightness.light,
          ),
          child: Column(
            children: [
              ClipRect(
                child: Align(
                  alignment: Alignment.bottomCenter,
                  heightFactor: t,
                  child: t == 0
                      ? const SizedBox(width: double.infinity)
                      : _Bar(
                          activity: _activity,
                          progress: _progress,
                          name: _name,
                          top: media.padding.top,
                        ),
                ),
              ),
              Expanded(
                // The bar takes the place of the status bar while it shows.
                child: MediaQuery(
                  data: media.copyWith(
                    padding: media.padding.copyWith(
                      top: media.padding.top * (1 - t),
                    ),
                  ),
                  child: child!,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({
    required this.activity,
    required this.progress,
    required this.name,
    required this.top,
  });

  final Activity activity;
  final double? progress;
  final String? name;
  final double top;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (activity) {
      Activity.sync => (AppIcons.sync, 'Syncing library'),
      Activity.model => (AppIcons.download, 'Downloading ${name ?? 'model'}'),
      Activity.analyze => (AppIcons.analyze, 'Analyzing photos'),
    };
    final progress = this.progress;
    return Material(
      color: AppColors.deep,
      child: Padding(
        padding: EdgeInsets.only(top: top),
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Row(
                  children: [
                    Icon(icon, size: 16, color: AppColors.floral),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    if (progress != null)
                      Text(
                        '${(progress * 100).floor()}%',
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.floral,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                  ],
                ),
              ),
              LinearProgressIndicator(
                value: progress,
                minHeight: 3,
                color: AppColors.floral,
                backgroundColor: Colors.white24,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
