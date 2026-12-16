import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/providers.dart';
import '../../../core/timeline/timeline_controller.dart';
import '../../../core/widgets/common.dart';
import 'selection_bar.dart';
import 'timeline_view.dart';

class PhotosTabScreen extends ConsumerWidget {
  const PhotosTabScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final timeline = ref.watch(timelineProvider);
    final state = timeline.value;
    final selecting = ref.watch(selectionProvider.select((s) => s.isNotEmpty));
    return PopScope(
      // Back ends the selection first.
      canPop: !selecting,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) ref.read(selectionProvider.notifier).clear();
      },
      child: ColoredBox(
        color: AppColors.background,
        child: SafeArea(
          bottom: false,
          child: Column(
            children: [
              ColoredBox(
                color: Colors.white,
                child: SizedBox(
                  width: double.infinity,
                  child: selecting ? const SelectionBar() : const AppHeader(),
                ),
              ),
              Expanded(
                child: state != null
                    ? TimelineView(state: state)
                    : timeline.hasError
                    ? ErrorView(
                        error: timeline.error!,
                        onRetry: ref.read(timelineProvider.notifier).refresh,
                      )
                    : const Center(child: CircularProgressIndicator()),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
