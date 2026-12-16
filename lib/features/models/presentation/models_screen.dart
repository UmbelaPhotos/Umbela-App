import 'dart:async';

import 'package:connectrpc/connect.dart' show ConnectException;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_icons.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/activity.dart';
import '../../../core/data/models.dart';
import '../../../core/data/repositories.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';

/// Which models run on this phone.
class ModelsScreen extends ConsumerStatefulWidget {
  const ModelsScreen({super.key});

  @override
  ConsumerState<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends ConsumerState<ModelsScreen> {
  bool _busy = false;

  Future<void> _change(Future<void> Function(AiRepository ai) change) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    try {
      await change(ref.read(aiRepositoryProvider));
      // Everything the models answer is asked again.
      container
        ..invalidate(photoDetailsProvider)
        ..invalidate(photoSearchProvider)
        ..invalidate(aiModelsProvider);
      await container.read(aiModelsProvider.future);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Could not change the model')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  /// Apart from [_change]: the rest stays usable while it downloads.
  Future<void> _download(AiModel model) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(aiRepositoryProvider).downloadModel(model.id);
      if (mounted) ref.invalidate(aiModelsProvider);
    } catch (e) {
      debugPrint('could not download ${model.name}: $e');
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(_why(model, e))));
    }
  }

  static String _why(AiModel model, Object e) => switch (e) {
    StateError() => e.message,
    ConnectException() =>
      'Could not download ${model.name}: ${e.code.name}, ${e.message}',
    TimeoutException() =>
      'Could not download ${model.name}: the server stopped sending it. '
          'Try again and it goes on from where it was.',
    _ => 'Could not download ${model.name}',
  };

  @override
  Widget build(BuildContext context) {
    final models = ref.watch(aiModelsProvider);
    final downloading = {
      ...?ref
          .watch(
            activityProvider.select((a) => a[Activity.model]?.ids.join(',')),
          )
          ?.split(','),
    };
    Future<void> reload() => reloadProvider(ref, aiModelsProvider);
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              color: Colors.white,
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: const Row(
                children: [
                  RoundBackButton(),
                  SizedBox(width: 12),
                  Text('AI models', style: AppTypography.title),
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
              child: models.when(
                skipLoadingOnRefresh: true,
                skipLoadingOnReload: true,
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(error: e, onRetry: reload),
                data: (list) => PullRefresh(
                  onRefresh: reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    children: _sections(list, downloading),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(List<AiModel> models, Set<String> downloading) {
    Widget builtIn(AiModelType type, String title) => _Select(
      title: title,
      model: models.where((m) => m.type == type).firstOrNull,
      downloading: downloading,
      onDownload: _download,
      onChanged: _busy
          ? null
          : (m, on) => _change((ai) => ai.setModel(m.id, active: on)),
    );
    Widget own(AiModelType type) => _Own(
      models: [
        for (final m in models)
          if (m.type == type) m,
      ],
      downloading: downloading,
      onDownload: _download,
      onAuto: _busy
          ? null
          : (m, on) => _change((ai) => ai.setModel(m.id, active: on)),
      onRemove: _busy ? null : (m) => _change((ai) => ai.removeModel(m.id)),
    );
    return [
      const SectionTitle('People'),
      const SizedBox(height: 10),
      builtIn(AiModelType.faceDetection, 'Face detection'),
      const SizedBox(height: 10),
      builtIn(AiModelType.faceEmbedding, 'Face recognition'),
      const SizedBox(height: 22),
      const SectionTitle('Search'),
      const SizedBox(height: 10),
      builtIn(AiModelType.imageSearch, 'Image search'),
      const SizedBox(height: 10),
      builtIn(AiModelType.textSearch, 'Text search'),
      const SizedBox(height: 22),
      const SectionTitle('Detection'),
      const SizedBox(height: 10),
      own(AiModelType.detection),
      const SizedBox(height: 22),
      const SectionTitle('Classification'),
      const SizedBox(height: 10),
      own(AiModelType.classification),
      const SizedBox(height: 22),
      const Text(
        'Models are only downloaded over Wi-Fi. Add yours on the server with '
        'umbela-cli add-ai-model.',
        textAlign: TextAlign.center,
        style: AppTypography.caption,
      ),
    ];
  }
}

/// A bundled model: the default one, or none.
class _Select extends StatelessWidget {
  const _Select({
    required this.title,
    required this.model,
    required this.downloading,
    required this.onDownload,
    required this.onChanged,
  });

  final String title;
  final AiModel? model;
  final Set<String> downloading;
  final void Function(AiModel) onDownload;
  final void Function(AiModel, bool)? onChanged;

  @override
  Widget build(BuildContext context) {
    final model = this.model;
    final on = model?.active ?? false;
    return UmbelaCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: AppTypography.bodyBold),
          const SizedBox(height: 6),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: AppColors.inputBg,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<bool>(
                    key: ValueKey('select-${model?.id}'),
                    value: on,
                    isDense: true,
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    borderRadius: BorderRadius.circular(AppRadius.r16),
                    dropdownColor: Colors.white,
                    // Merged: on its own it would drop the app's font.
                    style: DefaultTextStyle.of(context).style
                        .merge(AppTypography.label),
                    onChanged: onChanged == null || model == null
                        ? null
                        : (value) {
                            if (value != null && value != on) {
                              onChanged!(model, value);
                            }
                          },
                    items: [
                      DropdownMenuItem(
                        value: true,
                        child: Text('${model?.name ?? ''} (default)'),
                      ),
                      const DropdownMenuItem(value: false, child: Text('None')),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Turned off, there is nothing to download.
              if (model != null && on)
                _Status(
                  model: model,
                  downloading: downloading.contains(model.id),
                  onDownload: onDownload,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Whether the files of a model are on the phone, on their way, or missing.
class _Status extends StatelessWidget {
  const _Status({
    required this.model,
    required this.downloading,
    required this.onDownload,
  });

  final AiModel model;
  final bool downloading;
  final void Function(AiModel) onDownload;

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: 36,
    child: Center(
      child: downloading
          ? const Tooltip(
              message: 'Downloading',
              child: SizedBox.square(
                dimension: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppColors.stem,
                ),
              ),
            )
          : model.downloaded
          ? const Tooltip(
              message: 'Downloaded',
              child: Icon(
                AppIcons.downloaded,
                size: 20,
                color: AppColors.torOnline,
              ),
            )
          : IconButton(
              key: ValueKey('download-${model.id}'),
              tooltip: 'Download',
              padding: EdgeInsets.zero,
              icon: const Icon(
                AppIcons.download,
                size: 20,
                color: AppColors.stem,
              ),
              onPressed: () => onDownload(model),
            ),
    ),
  );
}

/// The models the user added of one type.
class _Own extends StatelessWidget {
  const _Own({
    required this.models,
    required this.downloading,
    required this.onDownload,
    required this.onAuto,
    required this.onRemove,
  });

  final List<AiModel> models;
  final Set<String> downloading;
  final void Function(AiModel) onDownload;
  final void Function(AiModel, bool)? onAuto;
  final void Function(AiModel)? onRemove;

  @override
  Widget build(BuildContext context) => UmbelaCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (models.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No models', style: AppTypography.caption),
          ),
        for (final m in models)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Flexible(
                            child: Text(
                              m.name,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.bodyBold,
                            ),
                          ),
                          const SizedBox(width: 6),
                          _Status(
                            model: m,
                            downloading: downloading.contains(m.id),
                            onDownload: onDownload,
                          ),
                        ],
                      ),
                    ),
                    if (m.downloaded)
                      IconButton(
                        key: ValueKey('remove-${m.id}'),
                        tooltip: 'Remove from phone',
                        visualDensity: VisualDensity.compact,
                        icon: const Icon(
                          AppIcons.trash,
                          size: 18,
                          color: AppColors.stem,
                        ),
                        onPressed: onRemove == null ? null : () => onRemove!(m),
                      ),
                  ],
                ),
                InkWell(
                  onTap: onAuto == null ? null : () => onAuto!(m, !m.active),
                  child: Row(
                    children: [
                      Checkbox(
                        key: ValueKey('auto-${m.id}'),
                        value: m.active,
                        activeColor: AppColors.bulb,
                        visualDensity: VisualDensity.compact,
                        onChanged: onAuto == null
                            ? null
                            : (on) => onAuto!(m, on ?? false),
                      ),
                      const Text(
                        'Run on all photos',
                        style: AppTypography.caption,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );
}
