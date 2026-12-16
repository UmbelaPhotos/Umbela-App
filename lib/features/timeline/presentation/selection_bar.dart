import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/data/models.dart';
import '../../../core/providers.dart';
import '../../../core/utils/image_helpers.dart';

String _photos(int n) => n == 1 ? '1 photo' : '$n photos';

/// What can be done with the picked photos, in place of the header.
class SelectionBar extends ConsumerStatefulWidget {
  const SelectionBar({super.key});

  @override
  ConsumerState<SelectionBar> createState() => _SelectionBarState();
}

class _SelectionBarState extends ConsumerState<SelectionBar> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text(e is StateError ? e.message : failure)),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _share() => _run(() async {
    final photos = ref.read(photoRepositoryProvider);
    final ids = ref.read(selectionProvider).toList();
    final files = [
      for (var i = 0; i < ids.length; i++)
        shareableImage(await photos.fullImage(ids[i]), 'photo_${i + 1}'),
    ];
    await SharePlus.instance.share(ShareParams(files: files));
  }, 'Could not share the photos');

  /// Marks them all; when they all are already, unmarks them.
  Future<void> _favorite() => _run(() async {
    final photos = ref.read(photoRepositoryProvider);
    final selection = ref.read(selectionProvider.notifier);
    final messenger = ScaffoldMessenger.of(context);
    final ids = ref.read(selectionProvider).toList();
    final off = [
      for (final id in ids)
        if (!(await photos.details(id)).favorite) id,
    ];
    for (final id in off.isEmpty ? ids : off) {
      await photos.toggleFavorite(id);
    }
    selection.clear();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          off.isEmpty ? 'Removed from favorites' : 'Added to favorites',
        ),
      ),
    );
  }, 'Could not update favorites');

  Future<void> _analyze() => _run(() async {
    final ai = ref.read(aiRepositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    // It goes on after this bar is gone.
    final container = ProviderScope.containerOf(context);
    final ids = ref.read(selectionProvider).toList();
    final own = [
      for (final m in await ai.models())
        if (!m.type.builtIn) m,
    ];
    if (!mounted) return;
    var models = <String>{};
    if (own.isNotEmpty) {
      final chosen = await showModalBottomSheet<Set<String>>(
        context: context,
        // Over the tab bar.
        useRootNavigator: true,
        backgroundColor: Colors.white,
        builder: (_) => _Models(own, photos: ids.length),
      );
      if (chosen == null) return;
      models = chosen;
    }
    container.read(selectionProvider.notifier).clear();
    await ai.analyze(ids, models);
    container.invalidate(photoDetailsProvider);
    messenger.showSnackBar(
      SnackBar(content: Text('Analyzed ${_photos(ids.length)}')),
    );
  }, 'Could not analyze the photos');

  @override
  Widget build(BuildContext context) {
    final count = ref.watch(selectionProvider).length;
    Widget action(IconData icon, String name, VoidCallback onPressed) =>
        IconButton(
          key: ValueKey('selection-$name'),
          tooltip: name,
          icon: Icon(icon, color: AppColors.deep),
          onPressed: _busy ? null : onPressed,
        );
    return Padding(
      // As tall as the header it replaces.
      padding: const EdgeInsets.fromLTRB(8, 7, 8, 7),
      child: Row(
        children: [
          action(
            AppIcons.close,
            'Cancel',
            ref.read(selectionProvider.notifier).clear,
          ),
          Expanded(child: Text('$count selected', style: AppTypography.title)),
          action(AppIcons.share2, 'Share', _share),
          action(AppIcons.heart, 'Favorite', _favorite),
          action(AppIcons.analyze, 'Analyze', _analyze),
        ],
      ),
    );
  }
}

/// Which of the user's models to run on the picked photos.
class _Models extends StatefulWidget {
  const _Models(this.models, {required this.photos});

  final List<AiModel> models;
  final int photos;

  @override
  State<_Models> createState() => _ModelsState();
}

class _ModelsState extends State<_Models> {
  late final _chosen = {for (final m in widget.models) m.id};

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Analyze ${_photos(widget.photos)}', style: AppTypography.title),
          const SizedBox(height: 8),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: [
                for (final m in widget.models)
                  CheckboxListTile(
                    key: ValueKey('analyze-${m.id}'),
                    value: _chosen.contains(m.id),
                    activeColor: AppColors.bulb,
                    title: Text(m.name, style: AppTypography.bodyBold),
                    subtitle: Text(
                      m.type == AiModelType.detection
                          ? 'Detection'
                          : 'Classification',
                      style: AppTypography.caption,
                    ),
                    onChanged: (on) => setState(
                      () =>
                          on == true ? _chosen.add(m.id) : _chosen.remove(m.id),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.deep),
            onPressed: () => Navigator.of(context).pop(_chosen),
            child: const Text('Analyze'),
          ),
        ],
      ),
    ),
  );
}
