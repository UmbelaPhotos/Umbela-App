import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../backup/backup_controller.dart';
import '../providers.dart';
import '../../app/theme/app_icons.dart';
import '../security/profile.dart';
import '../security/security_controller.dart';
import 'bridges_dialog.dart';
import 'common.dart';

Future<void> showSecuritySheet(BuildContext context) => showModalBottomSheet(
  context: context,
  // The root navigator, so the sheet covers the floating tab bar.
  useRootNavigator: true,
  // The sheet grows with its content (and scrolls when the screen is short).
  isScrollControlled: true,
  backgroundColor: Colors.white,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
  ),
  builder: (_) => const _SecuritySheet(),
);

class _SecuritySheet extends ConsumerWidget {
  const _SecuritySheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(securityProvider).value ?? const SecurityState();
    final profile = s.active;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (profile != null) ...[
              Row(
                children: [
                  ProfileCircle(profile: profile, size: 36),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      profile.name,
                      key: const ValueKey('sheet-profile-name'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
            ],
            const Text(
              'Seguridad',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                color: AppColors.ink,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Expanded(
                  child: Text(
                    'Pedir biometría cada vez',
                    style: TextStyle(fontSize: 14, color: AppColors.ink),
                  ),
                ),
                Switch(
                  key: const ValueKey('sheet-biometric'),
                  value: s.biometric,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppColors.bulb,
                  onChanged: (v) =>
                      ref.read(securityProvider.notifier).setBiometric(v),
                ),
              ],
            ),
            Text(
              s.biometric
                  ? 'La app se bloquea al salir y se abre con tu huella o rostro.'
                  : 'La app se abre sin pedir nada y no se bloquea al salir.',
              style: const TextStyle(fontSize: 12, color: AppColors.stem),
            ),
            if (profile != null) ...[
              const SizedBox(height: 18),
              _BridgesRow(profile),
            ],
            const SizedBox(height: 18),
            const _BackupSection(),
            const SizedBox(height: 18),
            const _ModelsRow(),
            const SizedBox(height: 18),
            PillButton(
              key: const ValueKey('sheet-switch-profile'),
              label: 'Cambiar de perfil',
              icon: AppIcons.user,
              onPressed: () {
                Navigator.of(context).pop();
                _leaveToLanding(ref);
              },
            ),
            if (profile != null) ...[
              const SizedBox(height: 10),
              PillButton(
                key: const ValueKey('sheet-remove-profile'),
                label: 'Eliminar perfil',
                ghost: true,
                onPressed: () => _confirmRemove(context, ref, profile),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _BridgesRow extends ConsumerWidget {
  const _BridgesRow(this.profile);
  final Profile profile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(securityProvider).value ?? const SecurityState();
    final own = profile.bridges.length;
    final summary = own > 0
        ? '$own ${own == 1 ? 'puente propio' : 'puentes propios'}'
        : s.defaultBridges.isNotEmpty
        ? 'Usa los ${s.defaultBridges.length} predeterminados'
        : 'Sin puentes: conecta directo a Tor';
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Puentes de Tor',
                style: TextStyle(fontSize: 14, color: AppColors.ink),
              ),
              Text(
                '$summary. Se usan la próxima vez que te conectes.',
                key: const ValueKey('sheet-bridges-summary'),
                style: const TextStyle(fontSize: 12, color: AppColors.stem),
              ),
            ],
          ),
        ),
        TextButton(
          key: const ValueKey('sheet-bridges'),
          onPressed: () => showBridgesDialog(context, profile),
          child: const Text('Configurar'),
        ),
      ],
    );
  }
}

class _ModelsRow extends StatelessWidget {
  const _ModelsRow();

  @override
  Widget build(BuildContext context) => Row(
    children: [
      const Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Modelos de IA',
              style: TextStyle(fontSize: 14, color: AppColors.ink),
            ),
            Text(
              'Personas, búsqueda, detección y clasificación.',
              style: TextStyle(fontSize: 12, color: AppColors.stem),
            ),
          ],
        ),
      ),
      TextButton(
        key: const ValueKey('sheet-models'),
        onPressed: () {
          final router = GoRouter.of(context);
          Navigator.of(context).pop();
          router.push('/models');
        },
        child: const Text('Elegir'),
      ),
    ],
  );
}

class _BackupSection extends ConsumerWidget {
  const _BackupSection();

  static String _describe(BackupState b) => switch (b.status) {
    BackupStatus.off => 'Sube las fotos de este teléfono, las que ya tienes y las nuevas, solo con Wi‑Fi.',
    BackupStatus.needsPermission => 'Falta el permiso para ver tus fotos. Actívalo en los ajustes del teléfono.',
    BackupStatus.waitingForWifi => 'Esperando una red Wi‑Fi.',
    BackupStatus.waitingForServer => 'Esperando a que el servidor esté listo.',
    BackupStatus.uploading =>
      'Subiendo… ${b.sent} enviadas de ${b.pending} por revisar.',
    BackupStatus.upToDate =>
      b.sent > 0
          ? 'Al día. Se enviaron ${b.sent} fotos.'
          : 'Al día. No hay fotos nuevas.',
    BackupStatus.failed =>
      'No se pudo subir${b.error == null ? '' : ': ${b.error}'}. '
          'Se reintenta en un minuto.',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(backupProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Subir fotos de este teléfono',
                style: TextStyle(fontSize: 14, color: AppColors.ink),
              ),
            ),
            Switch(
              key: const ValueKey('sheet-backup'),
              value: b.enabled,
              activeThumbColor: Colors.white,
              activeTrackColor: AppColors.bulb,
              onChanged: (v) => ref.read(backupProvider.notifier).setEnabled(v),
            ),
          ],
        ),
        Text(
          _describe(b),
          key: const ValueKey('sheet-backup-status'),
          style: const TextStyle(fontSize: 12, color: AppColors.stem),
        ),
        const Text(
          'Solo sube mientras la app está abierta y desbloqueada.',
          style: TextStyle(fontSize: 12, color: AppColors.stem),
        ),
      ],
    );
  }
}

/// Back to the landing page without forgetting anything: the session closes,
/// the KEKs stay in memory, so picking a profile there needs no new prompt.
void _leaveToLanding(WidgetRef ref) {
  ref.read(holdUnlockProvider.notifier).set(true);
  ref.read(sessionTokenProvider.notifier).clear();
  ref.read(pendingUnlockProvider.notifier).set(false);
  if (!useMock) ref.read(connectClientProvider).close();
}

Future<void> _confirmRemove(
  BuildContext context,
  WidgetRef ref,
  Profile profile,
) async {
  final ok = await showDialog<bool>(
    context: context,
    builder: (_) => AlertDialog(
      title: Text('¿Eliminar "${profile.name}"?'),
      content: const Text(
        'Se borran de este teléfono su acceso y su caché. Para volver tendrás '
        'que escanear el QR y escribir la contraseña otra vez.',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Cancelar'),
        ),
        TextButton(
          key: const ValueKey('confirm-remove-profile'),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Eliminar'),
        ),
      ],
    ),
  );
  if (ok != true) return;
  if (context.mounted) Navigator.of(context).pop();
  _leaveToLanding(ref);
  await ref.read(securityProvider.notifier).removeProfile(profile.id);
}
