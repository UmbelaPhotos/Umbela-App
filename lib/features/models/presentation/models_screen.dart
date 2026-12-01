import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../app/theme/app_typography.dart';
import '../../../core/data/models.dart';
import '../../../core/providers.dart';
import '../../../core/widgets/common.dart';

/// Which models of the server are in use.
class ModelsScreen extends ConsumerStatefulWidget {
  const ModelsScreen({super.key});

  @override
  ConsumerState<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends ConsumerState<ModelsScreen> {
  bool _busy = false;

  Future<void> _set(
    AiModelType type,
    String modelId, {
    bool active = true,
  }) async {
    if (_busy) return;
    final messenger = ScaffoldMessenger.of(context);
    final container = ProviderScope.containerOf(context);
    setState(() => _busy = true);
    try {
      await ref
          .read(aiRepositoryProvider)
          .setModel(type, modelId, active: active);
      // Everything the models answer is asked again.
      container.invalidate(photoDetailsProvider);
      if (type == AiModelType.search) {
        container.invalidate(photoSearchProvider);
      }
      container.invalidate(aiModelsProvider);
      await container.read(aiModelsProvider.future);
    } catch (_) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('No se pudo cambiar el modelo')),
        );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final models = ref.watch(aiModelsProvider);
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
                  Text('Modelos de IA', style: AppTypography.title),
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
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (e, _) => ErrorView(error: e, onRetry: reload),
                data: (list) => PullRefresh(
                  onRefresh: reload,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                    children: _sections(list),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _sections(List<AiModel> models) {
    List<AiModel> of(AiModelType type) => [
      for (final m in models)
        if (m.type == type) m,
    ];
    Widget inUse(AiModelType type, String title) => _InUse(
      key: ValueKey('in-use-${type.wire}'),
      title: title,
      name: of(type).where((m) => m.active).firstOrNull?.name ?? 'Incluido',
    );
    Widget switches(AiModelType type) => _Switches(
      models: of(type),
      onChanged: _busy ? null : (m, on) => _set(type, m.id, active: on),
    );
    return [
      const SectionTitle('Personas'),
      const SizedBox(height: 4),
      const Text(
        'Se cambian en el servidor con umbela-cli add-ai-model. Al hacerlo se '
        'borran las personas y sus nombres.',
        style: AppTypography.caption,
      ),
      const SizedBox(height: 10),
      inUse(AiModelType.faceDetection, 'Detección de caras'),
      const SizedBox(height: 10),
      inUse(AiModelType.faceEmbedding, 'Reconocimiento de caras'),
      const SizedBox(height: 22),
      const SectionTitle('Búsqueda'),
      const SizedBox(height: 10),
      _Select(
        type: AiModelType.search,
        title: 'Modelo de búsqueda',
        models: of(AiModelType.search),
        onSelect: _busy ? null : (id) => _set(AiModelType.search, id),
      ),
      const SizedBox(height: 22),
      const SectionTitle('Detección'),
      const SizedBox(height: 10),
      switches(AiModelType.detection),
      const SizedBox(height: 22),
      const SectionTitle('Clasificación'),
      const SizedBox(height: 10),
      switches(AiModelType.classification),
      const SizedBox(height: 22),
      const Text(
        'Los modelos se agregan en el servidor con umbela-cli add-ai-model.',
        textAlign: TextAlign.center,
        style: AppTypography.caption,
      ),
    ];
  }
}

/// A model that cannot be changed from the app.
class _InUse extends StatelessWidget {
  const _InUse({super.key, required this.title, required this.name});

  final String title;
  final String name;

  @override
  Widget build(BuildContext context) => UmbelaCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    child: Row(
      children: [
        Expanded(child: Text(title, style: AppTypography.bodyBold)),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            name,
            overflow: TextOverflow.ellipsis,
            style: AppTypography.caption,
          ),
        ),
      ],
    ),
  );
}

/// One model of a type is always in use: the bundled one or another.
class _Select extends StatelessWidget {
  const _Select({
    required this.type,
    required this.title,
    required this.models,
    required this.onSelect,
  });

  final AiModelType type;
  final String title;
  final List<AiModel> models;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    final selected = models.where((m) => m.active).firstOrNull?.id ?? '';
    return UmbelaCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(title, style: AppTypography.bodyBold)),
          const SizedBox(width: 10),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: AppColors.inputBg,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                key: ValueKey('select-${type.wire}'),
                value: selected,
                isDense: true,
                padding: const EdgeInsets.symmetric(vertical: 8),
                borderRadius: BorderRadius.circular(AppRadius.r16),
                dropdownColor: Colors.white,
                // Merged: on its own it would drop the app's font.
                style: DefaultTextStyle.of(context).style
                    .merge(AppTypography.label),
                onChanged: onSelect == null
                    ? null
                    : (id) {
                        if (id != null && id != selected) onSelect!(id);
                      },
                items: [
                  const DropdownMenuItem(value: '', child: Text('Incluido')),
                  for (final m in models)
                    DropdownMenuItem(
                      value: m.id,
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 140),
                        child: Text(m.name, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Any number of these models can be on.
class _Switches extends StatelessWidget {
  const _Switches({required this.models, required this.onChanged});

  final List<AiModel> models;
  final void Function(AiModel, bool)? onChanged;

  @override
  Widget build(BuildContext context) => UmbelaCard(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (models.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('No hay modelos', style: AppTypography.caption),
          ),
        for (final m in models)
          Row(
            children: [
              Expanded(
                child: Text(
                  m.name,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.bodyBold,
                ),
              ),
              Switch(
                key: ValueKey('switch-model-${m.id}'),
                value: m.active,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.bulb,
                onChanged: onChanged == null ? null : (on) => onChanged!(m, on),
              ),
            ],
          ),
      ],
    ),
  );
}
