import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../network/bridges.dart';
import '../security/profile.dart';
import '../security/security_controller.dart';

/// Where the user sets the Tor bridges of one profile.
Future<void> showBridgesDialog(BuildContext context, Profile profile) =>
    showDialog<void>(context: context, builder: (_) => _BridgesDialog(profile));

class _BridgesDialog extends ConsumerStatefulWidget {
  const _BridgesDialog(this.profile);
  final Profile profile;

  @override
  ConsumerState<_BridgesDialog> createState() => _BridgesDialogState();
}

class _BridgesDialogState extends ConsumerState<_BridgesDialog> {
  late final _text = TextEditingController(
    text: widget.profile.bridges.join('\n'),
  );
  String? _error;
  bool _makeDefault = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final parsed = parseBridges(_text.text);
    if (parsed.error != null) {
      setState(() => _error = parsed.error);
      return;
    }
    await ref
        .read(securityProvider.notifier)
        .setBridges(widget.profile.id, parsed.lines, makeDefault: _makeDefault);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(securityProvider).value ?? const SecurityState();
    // Lists saved elsewhere that can be copied here.
    final sources = <(String, List<String>)>[
      if (s.defaultBridges.isNotEmpty) ('Predeterminados', s.defaultBridges),
      for (final p in s.profiles)
        if (p.id != widget.profile.id && p.bridges.isNotEmpty)
          (p.name, p.bridges),
    ];
    final usesDefault =
        widget.profile.bridges.isEmpty && s.defaultBridges.isNotEmpty;
    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.r28),
      ),
      title: Text('Puentes de ${widget.profile.name}'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              usesDefault
                  ? 'Este perfil usa los puentes predeterminados. Escribe '
                        'otros aquí para que use los suyos.'
                  : 'Si tu red bloquea Tor, pega aquí uno por línea:\n'
                        'IP:puerto HUELLA\n'
                        'Vacío: conecta directo (o con los predeterminados).',
              style: const TextStyle(fontSize: 12.5, color: AppColors.stem),
            ),
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('bridges-text'),
              controller: _text,
              minLines: 3,
              maxLines: 6,
              autocorrect: false,
              enableSuggestions: false,
              style: const TextStyle(fontSize: 12.5, fontFamily: 'monospace'),
              decoration: const InputDecoration(
                hintText:
                    '203.0.113.7:443 0123456789ABCDEF0123456789ABCDEF01234567',
              ),
            ),
            if (sources.isNotEmpty)
              PopupMenuButton<List<String>>(
                key: const ValueKey('bridges-import'),
                tooltip: 'Importar puentes guardados',
                onSelected: (lines) =>
                    setState(() => _text.text = lines.join('\n')),
                itemBuilder: (_) => [
                  for (final (name, lines) in sources)
                    PopupMenuItem(
                      value: lines,
                      child: Text('$name (${lines.length})'),
                    ),
                ],
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Text(
                    'Importar de otro perfil',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: AppColors.deep,
                    ),
                  ),
                ),
              ),
            CheckboxListTile(
              key: const ValueKey('bridges-default'),
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              dense: true,
              value: _makeDefault,
              onChanged: (v) => setState(() => _makeDefault = v ?? false),
              title: const Text(
                'Usar como predeterminados',
                style: TextStyle(fontSize: 13),
              ),
              subtitle: const Text(
                'Para los perfiles sin puentes propios y para vincular '
                'servidores nuevos.',
                style: TextStyle(fontSize: 11.5),
              ),
            ),
            if (_error != null)
              Text(
                _error!,
                key: const ValueKey('bridges-error'),
                style: const TextStyle(
                  fontSize: 12.5,
                  color: AppColors.destructive,
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        TextButton(
          key: const ValueKey('bridges-save'),
          onPressed: _save,
          child: const Text('Guardar'),
        ),
      ],
    );
  }
}
