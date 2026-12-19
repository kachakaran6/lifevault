import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';

/// Settings screen: themes, 5 accent palettes, app lock, privacy, backup, delete-all.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setupOrChangePin(BuildContext context, WidgetRef ref) async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;

    final pin = await showDialog<String>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Set local PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Choose a 4 to 6 digit PIN. Because LifeVault is offline-only, '
                'a forgotten PIN cannot be reset remotely.',
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: pinCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'New PIN',
                  counterText: '',
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: confirmCtrl,
                keyboardType: TextInputType.number,
                obscureText: true,
                maxLength: 6,
                decoration: const InputDecoration(
                  labelText: 'Confirm PIN',
                  counterText: '',
                ),
              ),
              if (error != null) ...[
                const SizedBox(height: AppTokens.space8),
                Text(
                  error!,
                  style: TextStyle(color: Theme.of(ctx).colorScheme.error),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(null),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!RegExp(r'^\d{4,6}$').hasMatch(pinCtrl.text.trim())) {
                  setState(() => error = 'PIN must be 4 to 6 digits.');
                  return;
                }
                if (pinCtrl.text.trim() != confirmCtrl.text.trim()) {
                  setState(() => error = 'PINs do not match.');
                  return;
                }
                Navigator.of(ctx).pop(pinCtrl.text.trim());
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );

    if (pin == null) return;
    await ref.read(keyManagerProvider).setPin(pin);
    final current = await ref.read(appSettingsProvider.future);
    await ref
        .read(appSettingsProvider.notifier)
        .updateSettings(current.copyWith(appLockEnabled: true));
    if (context.mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('App lock enabled.')));
    }
  }

  Future<void> _deleteAllLocalData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDestructiveDialog(
      context,
      title: 'Delete all local data?',
      message:
          'This permanently erases ALL profiles, medical records, encrypted documents, '
          'contacts, doctors, hospitals, insurance policies, PIN, and local encryption keys '
          'from this device.\n\nThis cannot be undone unless you have an encrypted backup.',
      confirmLabel: 'Erase everything',
    );
    if (!confirmed) return;

    await ref.read(repositoryProvider).clearAllDatabaseTables();
    await ref.read(keyManagerProvider).deleteAllKeys();
    ref.read(sessionLockedProvider.notifier).unlock();
    ref.read(dataRevisionProvider.notifier).bump();
    if (context.mounted) {
      context.go('/onboarding');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(appSettingsProvider);
    final vaultBytes = ref.watch(vaultStorageBytesProvider).value ?? 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings & Backup')),
      body: settingsAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'Could not load settings.'),
        data: (settings) {
          final currentTheme = AppThemePreference.fromId(settings.themeMode);
          final currentAccent = AppAccentId.fromId(settings.accentId);

          return ListView(
            padding: const EdgeInsets.all(AppTokens.gutter),
            children: [
              // Appearance: Light / Dark / System + 5 Accents
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Appearance',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppTokens.space12),
                    SegmentedButton<AppThemePreference>(
                      segments: AppThemePreference.values
                          .map(
                            (m) =>
                                ButtonSegment(value: m, label: Text(m.label)),
                          )
                          .toList(),
                      selected: {currentTheme},
                      onSelectionChanged: (sel) async {
                        await ref
                            .read(appSettingsProvider.notifier)
                            .updateSettings(
                              settings.copyWith(themeMode: sel.first.id),
                            );
                      },
                    ),
                    const SizedBox(height: AppTokens.space16),
                    Text(
                      'Accent palette',
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Wrap(
                      spacing: AppTokens.space8,
                      runSpacing: AppTokens.space8,
                      children: AppAccentId.values.map((accent) {
                        final selected = accent == currentAccent;
                        return ChoiceChip(
                          selected: selected,
                          avatar: CircleAvatar(
                            backgroundColor: accent.lightPrimary,
                            radius: 8,
                          ),
                          label: Text(accent.label),
                          onSelected: (_) async {
                            await ref
                                .read(appSettingsProvider.notifier)
                                .updateSettings(
                                  settings.copyWith(accentId: accent.id),
                                );
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    Text(
                      'Emergency Mode always uses fixed high-contrast colours.',
                      style: Theme.of(context).textTheme.labelSmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),

              // Security & App Lock
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Security & app lock',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('PIN app lock'),
                      subtitle: const Text(
                        'Require PIN when opening or resuming LifeVault',
                      ),
                      value: settings.appLockEnabled,
                      onChanged: (enabled) async {
                        if (enabled) {
                          await _setupOrChangePin(context, ref);
                        } else {
                          await ref.read(keyManagerProvider).clearPin();
                          await ref
                              .read(appSettingsProvider.notifier)
                              .updateSettings(
                                settings.copyWith(
                                  appLockEnabled: false,
                                  biometricEnabled: false,
                                ),
                              );
                        }
                      },
                    ),
                    if (settings.appLockEnabled) ...[
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const Icon(Icons.pin_outlined),
                        title: const Text('Change PIN'),
                        onTap: () => _setupOrChangePin(context, ref),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Biometric unlock'),
                        subtitle: const Text('PIN always remains as fallback'),
                        value: settings.biometricEnabled,
                        onChanged: (bio) async {
                          await ref
                              .read(appSettingsProvider.notifier)
                              .updateSettings(
                                settings.copyWith(biometricEnabled: bio),
                              );
                        },
                      ),
                    ],
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Hide screen in recents'),
                      subtitle: const Text(
                        'Blocks screenshots and recent-apps preview (FLAG_SECURE)',
                      ),
                      value: settings.secureScreenEnabled,
                      onChanged: (secure) async {
                        await ref
                            .read(keyManagerProvider)
                            .setSecureScreenEnabled(secure);
                        await ref
                            .read(appSettingsProvider.notifier)
                            .updateSettings(
                              settings.copyWith(secureScreenEnabled: secure),
                            );
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),

              // Backup & Storage
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backup & storage',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.backup_outlined),
                      title: const Text('Encrypted backup & restore'),
                      subtitle: Text(
                        settings.lastBackupAt != null
                            ? 'Last backup: ${AppFormatters.formatIsoDate(settings.lastBackupAt)}'
                            : 'No backup created yet',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/backup'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.storage_outlined),
                      title: const Text('Encrypted document vault'),
                      subtitle: Text(AppFormatters.formatBytes(vaultBytes)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),

              // Privacy & Disclaimer
              const DisclaimerBanner(text: AppConfig.medicalDisclaimer),
              const SizedBox(height: AppTokens.space16),

              // Danger zone
              SectionCard(
                borderColor: AppTokens.emergencyRed,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Danger zone',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: AppTokens.emergencyRed,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space8),
                    const Text(
                      'Permanently erase all records, encrypted files, and local keys from this device.',
                    ),
                    const SizedBox(height: AppTokens.space12),
                    SizedBox(
                      width: double.infinity,
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppTokens.emergencyRed,
                          side: const BorderSide(color: AppTokens.emergencyRed),
                        ),
                        onPressed: () => _deleteAllLocalData(context, ref),
                        icon: const Icon(Icons.delete_forever_outlined),
                        label: const Text('Delete all local data'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space16),
              Center(
                child: Text(
                  '${AppConfig.appName} v1.0.0 (${AppConfig.applicationId})',
                  style: Theme.of(context).textTheme.labelSmall,
                ),
              ),
              const SizedBox(height: AppTokens.space24),
            ],
          );
        },
      ),
    );
  }
}
