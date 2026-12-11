import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/data/models.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/photo_grid.dart';
import '../../viewer/presentation/photo_viewer_screen.dart';

/// Photos sent to the trash: restore them or erase them for good.
class TrashScreen extends ConsumerStatefulWidget {
  const TrashScreen({super.key});

  @override
  ConsumerState<TrashScreen> createState() => _TrashScreenState();
}

class _TrashScreenState extends ConsumerState<TrashScreen> {
  bool _busy = false;

  Future<void> _run(Future<void> Function() action, String failure) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(failure)));
      return;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    ref.invalidate(trashProvider);
    refreshPhotoLists(ref);
  }

  Future<bool> _confirm(String title, String body, String action) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.r28),
        ),
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            key: const ValueKey('confirm-erase'),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              action,
              style: const TextStyle(color: AppColors.destructive),
            ),
          ),
        ],
      ),
    );
    return ok == true && mounted;
  }

  Future<void> _emptyTrash() async {
    if (!await _confirm(
      'Empty the trash?',
      'Every photo in the trash is erased from the server, with its '
          'thumbnail. This cannot be undone.',
      'Empty',
    )) {
      return;
    }
    await _run(
      ref.read(photoRepositoryProvider).emptyTrash,
      'Could not empty the trash',
    );
  }

  Future<void> _erase(Photo p) async {
    if (!await _confirm(
      'Delete for good?',
      'The photo is erased from the server. This cannot be undone.',
      'Delete',
    )) {
      return;
    }
    await _run(
      () => ref.read(photoRepositoryProvider).deletePermanently(p.id),
      'Could not delete the photo',
    );
  }

  Future<void> _open(TrashedPhoto t) async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.white,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Deleted ${_ago(t.deletedAt)}',
                style: const TextStyle(fontSize: 13, color: AppColors.stem),
              ),
              const SizedBox(height: 12),
              PillButton(
                key: const ValueKey('trash-restore'),
                label: 'Restore',
                onPressed: () => Navigator.pop(ctx, 'restore'),
              ),
              const SizedBox(height: 10),
              PillButton(
                key: const ValueKey('trash-erase'),
                label: 'Delete for good',
                ghost: true,
                onPressed: () => Navigator.pop(ctx, 'erase'),
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted) return;
    if (choice == 'restore') {
      await _run(
        () => ref.read(photoRepositoryProvider).restore(t.photo.id),
        'Could not restore the photo',
      );
    } else if (choice == 'erase') {
      await _erase(t.photo);
    }
  }

  static String _ago(DateTime at) {
    final days = DateTime.now().difference(at).inDays;
    return switch (days) {
      0 => 'today',
      1 => 'yesterday',
      _ => '$days days ago',
    };
  }

  @override
  Widget build(BuildContext context) {
    final trash = ref.watch(trashProvider);
    Future<void> reload() => reloadProvider(ref, trashProvider);
    final isEmpty = trash.value?.isEmpty ?? true;
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
              child: Row(
                children: [
                  const RoundBackButton(),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text('Trash', style: AppTypography.title),
                  ),
                  TextButton(
                    key: const ValueKey('trash-empty'),
                    onPressed: isEmpty || _busy ? null : _emptyTrash,
                    child: const Text(
                      'Empty',
                      style: TextStyle(color: AppColors.destructive),
                    ),
                  ),
                ],
              ),
            ),
            SizedBox(
              height: 3,
              child: _busy
                  ? const LinearProgressIndicator(color: AppColors.deep)
                  : null,
            ),
            Expanded(
              child: trash.when(
                skipLoadingOnRefresh: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(error: e, onRetry: reload),
                data: (list) {
                  final byId = {for (final t in list) t.photo.id: t};
                  return PullRefresh(
                    onRefresh: reload,
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        if (list.isEmpty)
                          const SliverFillRemaining(
                            hasScrollBody: false,
                            child: Center(
                              child: Text(
                                'The trash is empty',
                                key: ValueKey('trash-none'),
                                style: TextStyle(color: AppColors.stem),
                              ),
                            ),
                          )
                        else
                          ...timelineSlivers([
                            for (final t in list) t.photo,
                          ], (p) => _open(byId[p.id]!)),
                        const SliverToBoxAdapter(child: SizedBox(height: 40)),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
