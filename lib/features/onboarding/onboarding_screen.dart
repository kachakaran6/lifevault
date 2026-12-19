import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// No-login first-launch onboarding explaining local-only storage & privacy (PRD §First launch).
class OnboardingScreen extends ConsumerWidget {
  const OnboardingScreen({super.key});

  Future<void> _completeAndGo(
    BuildContext context,
    WidgetRef ref,
    String route,
  ) async {
    final current = await ref.read(appSettingsProvider.future);
    await ref
        .read(appSettingsProvider.notifier)
        .updateSettings(current.copyWith(onboardingCompleted: true));
    if (context.mounted) {
      context.go(route);
    }
  }

  void _showPrivacySheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.gutter),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'How LifeVault protects your privacy',
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTokens.space16),
                const _InfoBullet(
                  icon: Icons.phonelink_lock_outlined,
                  title: 'Stored only on this device',
                  body:
                      'LifeVault has no account, login, ads, or cloud sync in MVP. '
                      'Records and documents stay inside encrypted app-private storage.',
                ),
                const _InfoBullet(
                  icon: Icons.enhanced_encryption_outlined,
                  title: 'Encrypted database and vault',
                  body:
                      'Structured records use an encrypted SQLite database (SQLCipher). '
                      'Imported PDFs and images are encrypted with AES-256-GCM.',
                ),
                const _InfoBullet(
                  icon: Icons.backup_outlined,
                  title: 'Important backup responsibility',
                  body:
                      'Because nothing is uploaded automatically, uninstalling LifeVault '
                      'or losing this device without an encrypted backup can permanently '
                      'erase your records.',
                ),
                const _InfoBullet(
                  icon: Icons.pin_outlined,
                  title: 'Optional app lock trade-offs',
                  body:
                      'You can enable a PIN and optional biometrics in Settings. '
                      'Note: in an emergency where you cannot unlock your phone, '
                      'keep a note or rely on device emergency info as appropriate.',
                ),
                const _InfoBullet(
                  icon: Icons.verified_user_outlined,
                  title: 'Permissions only when needed',
                  body:
                      'LifeVault never requests contacts, camera, or location permissions '
                      'at launch. You control every import, export, and call handoff.',
                ),
                const SizedBox(height: AppTokens.space16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    child: const Text('Got it'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(AppTokens.gutter),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),
              Center(
                child: BrandLogo(horizontal: true, reversed: isDark, size: 48),
              ),
              const SizedBox(height: AppTokens.space24),
              Text(
                AppConfig.tagline,
                style: theme.textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.space12),
              Text(
                'Keep essential medical profiles, documents, and emergency contacts '
                'organised on one device—ready even without internet.',
                style: theme.textTheme.bodyLarge?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTokens.space24),
              SectionCard(
                child: Column(
                  children: const [
                    _InfoBullet(
                      icon: Icons.wifi_off_outlined,
                      title: 'Works offline, no account required',
                      body:
                          'All core records and Emergency Mode work in airplane mode.',
                    ),
                    SizedBox(height: AppTokens.space12),
                    _InfoBullet(
                      icon: Icons.warning_amber_outlined,
                      title: 'No automatic cloud sync',
                      body:
                          'Create encrypted backups regularly. Uninstalling or resetting '
                          'this device without a backup may cause data loss.',
                    ),
                    SizedBox(height: AppTokens.space12),
                    _InfoBullet(
                      icon: Icons.medical_information_outlined,
                      title: 'User-entered information',
                      body:
                          'LifeVault does not diagnose, prescribe, or clinically verify '
                          'records. Get permission before adding another adult’s details.',
                    ),
                  ],
                ),
              ),
              const Spacer(),
              FilledButton.icon(
                onPressed: () => _completeAndGo(context, ref, '/profiles/new'),
                icon: const Icon(Icons.person_add_outlined),
                label: const Text('Create first profile'),
              ),
              const SizedBox(height: AppTokens.space12),
              OutlinedButton.icon(
                onPressed: () => _completeAndGo(context, ref, '/backup'),
                icon: const Icon(Icons.restore_outlined),
                label: const Text('Import encrypted backup'),
              ),
              const SizedBox(height: AppTokens.space8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton.icon(
                    onPressed: () => _showPrivacySheet(context),
                    icon: const Icon(Icons.privacy_tip_outlined, size: 18),
                    label: const Text('Learn about privacy'),
                  ),
                  TextButton(
                    onPressed: () => _completeAndGo(context, ref, '/home'),
                    child: const Text('Explore app first'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _InfoBullet extends StatelessWidget {
  const _InfoBullet({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 22, color: theme.colorScheme.primary),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodyMedium),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
