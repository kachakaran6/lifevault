import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_theme.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../l10n/app_strings.dart';

/// Clean Settings screen grouped into 3 simple cards:
/// Appearance (non-wrapping 3-segment theme + 5 ringed colour dots),
/// Security (clear high-contrast switches),
/// Backup & storage (2 plain rows with chevrons).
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
                'Choose a 4 to 6 digit PIN. A forgotten PIN cannot be reset remotely.',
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
                  style: TextStyle(
                    fontSize: 14,
                    color: Theme.of(ctx).colorScheme.error,
                  ),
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
      ).showSnackBar(const SnackBar(content: Text('PIN app lock enabled.')));
    }
  }

  Future<void> _deleteAllLocalData(BuildContext context, WidgetRef ref) async {
    final confirmed = await showConfirmDestructiveDialog(
      context,
      title: 'Delete all local data?',
      message:
          'This permanently erases all profiles, medical records, documents, '
          'contacts, doctors, hospitals, insurance policies, PIN, and keys.',
      confirmLabel: 'Delete everything',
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
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Settings',
        actions: [
          HelpIconButton(title: 'Settings', help: AppStrings.helpSettings),
        ],
      ),
      body: settingsAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'Could not load settings.'),
        data: (settings) {
          final currentTheme = AppThemePreference.fromId(settings.themeMode);
          final currentAccent = AppAccentId.fromId(settings.accentId);

          return ListView(
            padding: const EdgeInsets.all(AppTokens.screenPadding),
            children: [
              // 1. APPEARANCE
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Appearance', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppTokens.space12),
                    // 3 equal-width segments that NEVER wrap or break
                    _ThemeModeSelector(
                      selected: currentTheme,
                      onChanged: (pref) async {
                        await ref
                            .read(appSettingsProvider.notifier)
                            .updateSettings(
                              settings.copyWith(themeMode: pref.id),
                            );
                      },
                    ),
                    const SizedBox(height: AppTokens.space20),
                    Text('Accent colour', style: theme.textTheme.labelSmall),
                    const SizedBox(height: AppTokens.space12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: AppAccentId.values.map((accent) {
                        final isSelected = accent == currentAccent;
                        final dotColor = theme.brightness == Brightness.dark
                            ? accent.darkPrimary
                            : accent.lightPrimary;
                        return Semantics(
                          label: '${accent.label} accent colour',
                          selected: isSelected,
                          button: true,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(28),
                            onTap: () async {
                              await ref
                                  .read(appSettingsProvider.notifier)
                                  .updateSettings(
                                    settings.copyWith(accentId: accent.id),
                                  );
                            },
                            child: Container(
                              width: 48,
                              height: 48,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: isSelected
                                    ? Border.all(color: dotColor, width: 2.5)
                                    : null,
                              ),
                              child: Container(
                                width: 32,
                                height: 32,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: dotColor,
                                ),
                                child: isSelected
                                    ? Icon(
                                        Icons.check,
                                        size: 18,
                                        color:
                                            theme.brightness == Brightness.dark
                                            ? const Color(0xFF0C1220)
                                            : Colors.white,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.cardGap),

              // 2. SECURITY
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Security', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppTokens.space4),
                    SettingRow(
                      title: 'PIN app lock',
                      subtitle: 'Require PIN to open LifeVault',
                      switchValue: settings.appLockEnabled,
                      onSwitchChanged: (enabled) async {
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
                      const Divider(),
                      SettingRow(
                        title: 'Change PIN',
                        subtitle: 'Update your 4 to 6 digit lock PIN',
                        showChevron: true,
                        onTap: () => _setupOrChangePin(context, ref),
                      ),
                      const Divider(),
                      SettingRow(
                        title: 'Biometric unlock',
                        subtitle: 'PIN always remains as fallback',
                        switchValue: settings.biometricEnabled,
                        onSwitchChanged: (bio) async {
                          await ref
                              .read(appSettingsProvider.notifier)
                              .updateSettings(
                                settings.copyWith(biometricEnabled: bio),
                              );
                        },
                      ),
                    ],
                    const Divider(),
                    SettingRow(
                      title: 'Hide screen in recents',
                      subtitle: 'Blocks screenshots & previews',
                      switchValue: settings.secureScreenEnabled,
                      onSwitchChanged: (secure) async {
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
              const SizedBox(height: AppTokens.cardGap),

              // 3. BACKUP & STORAGE
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Backup & storage',
                      style: theme.textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppTokens.space4),
                    SettingRow(
                      title: 'Encrypted backup & restore',
                      subtitle: settings.lastBackupAt != null
                          ? 'Last backup: ${AppFormatters.formatIsoDate(settings.lastBackupAt)}'
                          : 'No backup yet',
                      showChevron: true,
                      onTap: () => context.push('/backup'),
                    ),
                    const Divider(),
                    SettingRow(
                      title: 'Document vault storage',
                      subtitle: AppFormatters.formatBytes(vaultBytes),
                      showChevron: true,
                      onTap: () => context.push('/documents'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.cardGap),

              // 4. HELP
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Help', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppTokens.space4),
                    SettingRow(
                      title: 'Replay guide',
                      subtitle: 'View the 4-step welcome and Do/Don’t guide',
                      showChevron: true,
                      onTap: () => context.push('/onboarding?replay=true'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.cardGap),

              // 5. ABOUT & ECOSYSTEM
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('About', style: theme.textTheme.titleMedium),
                    const SizedBox(height: AppTokens.space4),
                    SettingRow(
                      title: 'Our Apps',
                      subtitle: 'Explore more apps from Samyukt',
                      leadingIcon: Icons.apps_outlined,
                      showChevron: true,
                      onTap: () => context.push('/our-apps'),
                    ),
                    const Divider(),
                    SettingRow(
                      title: 'Share this app',
                      subtitle: 'Send LifeVault to family or friends',
                      leadingIcon: Icons.share_outlined,
                      showChevron: true,
                      onTap: () => ref.read(playEcosystemProvider).shareApp(),
                    ),
                    const Divider(),
                    SettingRow(
                      title: 'Rate Now',
                      subtitle: 'Open LifeVault on Google Play',
                      leadingIcon: Icons.star_outline,
                      showChevron: true,
                      onTap: () => ref.read(playEcosystemProvider).rateNow(),
                    ),
                    const Divider(),
                    SettingRow(
                      title: 'App version',
                      subtitle:
                          ref
                              .watch(packageMetadataProvider)
                              .value
                              ?.formattedVersion ??
                          'Loading version...',
                      leadingIcon: Icons.info_outline,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              // Danger action kept clearly separate
              SecondaryButton(
                label: 'Delete all local data',
                icon: Icons.delete_forever_outlined,
                foregroundColor: AppTokens.emergencyRed,
                borderColor: AppTokens.emergencyRed,
                onPressed: () => _deleteAllLocalData(context, ref),
              ),
              const SizedBox(height: AppTokens.space16),

              const DisclaimerBanner(compact: true),
              const SizedBox(height: AppTokens.space8),
              Center(
                child: TextButton(
                  onPressed: () =>
                      ref.read(playEcosystemProvider).openSamyuktWebsite(),
                  child: Text(
                    'Made with care by Samyukt',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: AppTokens.space16),
            ],
          );
        },
      ),
    );
  }
}

/// Custom 3-equal-width theme segmented control — NEVER wraps "System".
class _ThemeModeSelector extends StatelessWidget {
  const _ThemeModeSelector({required this.selected, required this.onChanged});

  final AppThemePreference selected;
  final ValueChanged<AppThemePreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(color: scheme.outline, width: 1),
      ),
      child: Row(
        children: AppThemePreference.values.map((mode) {
          final active = mode == selected;
          return Expanded(
            child: Semantics(
              button: true,
              selected: active,
              label: '${mode.label} theme',
              child: InkWell(
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                onTap: () => onChanged(mode),
                child: Container(
                  height: AppTokens.minTouchTarget - 4,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: active ? scheme.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Text(
                    mode.label,
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.fade,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: active ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
