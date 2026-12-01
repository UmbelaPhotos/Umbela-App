import 'package:flutter/material.dart';

import '../../../app/theme/app_colors.dart';
import '../../../app/theme/app_theme.dart';
import '../../../core/data/models.dart';
import '../../../core/widgets/common.dart';

String _scored(String label, double confidence) =>
    '$label · ${(confidence * 100).round()}%';

/// The boxes of every detection, drawn over a widget of the photo's shape.
class DetectionBoxes extends StatelessWidget {
  const DetectionBoxes(this.results, {super.key});
  final List<ModelResults> results;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: LayoutBuilder(
      builder: (_, c) => Stack(
        children: [
          for (final r in results)
            for (final d in r.detections)
              Positioned.fromRect(
                rect: Rect.fromLTRB(
                  d.box.left * c.maxWidth,
                  d.box.top * c.maxHeight,
                  d.box.right * c.maxWidth,
                  d.box.bottom * c.maxHeight,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    border: Border.all(color: AppColors.floral, width: 1.5),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _Tag(_scored(d.label, d.confidence)),
                  ),
                ),
              ),
        ],
      ),
    ),
  );
}

/// The classes of the whole photo, as tags.
class ClassificationTags extends StatelessWidget {
  const ClassificationTags(this.results, {super.key});
  final List<ModelResults> results;

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: Wrap(
      key: const ValueKey('viewer-classes'),
      spacing: 6,
      runSpacing: 6,
      children: [
        for (final r in results)
          for (final c in r.classifications)
            _Tag(_scored(c.label, c.confidence)),
      ],
    ),
  );
}

class _Tag extends StatelessWidget {
  const _Tag(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
    decoration: BoxDecoration(
      color: AppColors.bulb.withValues(alpha: 0.85),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      maxLines: 1,
      softWrap: false,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
  );
}

/// The part of the details sheet with what the models saw: detection first,
/// then classification. Empty when no model is on.
List<Widget> modelResultSections(List<ModelResults> results) => [
  for (final (type, title) in const [
    (AiModelType.detection, 'Detección'),
    (AiModelType.classification, 'Clasificación'),
  ])
    if (results.any((r) => r.type == type)) ...[
      const SizedBox(height: 18),
      SectionTitle(title),
      for (final r in results)
        if (r.type == type) _ModelRow(r),
    ],
];

class _ModelRow extends StatelessWidget {
  const _ModelRow(this.results);
  final ModelResults results;

  @override
  Widget build(BuildContext context) {
    final found = [
      for (final d in results.detections) _scored(d.label, d.confidence),
      for (final c in results.classifications) _scored(c.label, c.confidence),
    ];
    return Padding(
      key: ValueKey('model-results-${results.modelName}'),
      padding: const EdgeInsets.only(top: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            results.modelName,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: AppColors.ink,
            ),
          ),
          const SizedBox(height: 6),
          if (found.isEmpty)
            Text(
              results.pending ? 'Aún sin analizar' : 'Sin resultados',
              style: const TextStyle(fontSize: 12, color: AppColors.stem),
            )
          else
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final text in found)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.inputBg,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
