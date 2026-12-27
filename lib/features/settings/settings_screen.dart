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

/// Settings screen grouped with clear section eyebrows, labeled accent swatches,
/// PIN form sheet, and high-contrast controls.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  Future<void> _setupOrChangePin(BuildContext context, WidgetRef ref) async {
    final pinCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();
    String? error;
    var obscure = true;

    final pin = await showAppFormSheet<String>(
      context,
      title: 'Set local PIN',
      subtitle: 'A forgotten PIN cannot be reset remotely',
      primaryLabel: 'Save PIN',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Choose a 4 to 6 digit PIN to lock LifeVault on this device.',
            style: Theme.of(ctx).textTheme.bodyMedium,
          ),
          const SizedBox(height: AppTokens.space16),
          TextField(
            controller: pinCtrl,
            keyboardType: TextInputType.number,
            obscureText: obscure,
            maxLength: 6,
            decoration: InputDecoration(
              labelText: 'New PIN',
              counterText: '',
              prefixIcon: const Icon(Icons.pin_outlined),
              suffixIcon: IconButton(
                tooltip: obscure ? 'Show PIN' : 'Hide PIN',
                icon: Icon(
                  obscure
                      ? Icons.visibility_outlined
                      : Icons.visibility_off_outlined,
                ),
                onPressed: () => setState(() => obscure = !obscure),
              ),
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: confirmCtrl,
            keyboardType: TextInputType.number,
            obscureText: obscure,
            maxLength: 6,
            decoration: const InputDecoration(
              labelText: 'Confirm PIN',
              counterText: '',
              prefixIcon: Icon(Icons.pin_outlined),
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          if (error != null) ...[
            const SizedBox(height: AppTokens.space12),
            Text(
              error!,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Theme.of(ctx).colorScheme.error,
              ),
            ),
          ],
        ],
      ),
      onSubmit: (ctx, setState) => () {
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
              const SectionEyebrow('Appearance'),
              const SizedBox(height: AppTokens.space8),
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Theme', style: theme.textTheme.labelSmall),
                    const SizedBox(height: AppTokens.space8),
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
                        return Expanded(
                          child: Semantics(
                            label: '${accent.label} accent colour',
                            selected: isSelected,
                            button: true,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusMd,
                              ),
                              onTap: () async {
                                await ref
                                    .read(appSettingsProvider.notifier)
                                    .updateSettings(
                                      settings.copyWith(accentId: accent.id),
                                    );
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  vertical: AppTokens.space4,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      width: 44,
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: isSelected
                                            ? Border.all(
                                                color: dotColor,
                                                width: 2.5,
                                              )
                                            : null,
                                      ),
                                      child: Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: dotColor,
                                        ),
                                        child: isSelected
                                            ? Icon(
                                                Icons.check,
                                                size: 18,
                                                color:
                                                    theme.brightness ==
                                                        Brightness.dark
                                                    ? AppTokens.darkBackground
                                                    : Colors.white,
                                              )
                                            : null,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      accent.label,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 14,
                                        fontWeight: isSelected
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                        color: isSelected
                                            ? theme.colorScheme.onSurface
                                            : theme
                                                  .colorScheme
                                                  .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              // 2. SECURITY
              const SectionEyebrow('Security'),
              const SizedBox(height: AppTokens.space8),
              InfoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.cardPadding,
                  vertical: AppTokens.space4,
                ),
                child: Column(
                  children: [
                    SettingRow(
                      leadingIcon: Icons.lock_outline,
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
                        leadingIcon: Icons.pin_outlined,
                        title: 'Change PIN',
                        subtitle: 'Update your 4 to 6 digit lock PIN',
                        showChevron: true,
                        onTap: () => _setupOrChangePin(context, ref),
                      ),
                      const Divider(),
                      SettingRow(
                        leadingIcon: Icons.fingerprint,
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
                      leadingIcon: Icons.visibility_off_outlined,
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
              const SizedBox(height: AppTokens.space24),

              // 3. BACKUP & STORAGE
              const SectionEyebrow('Backup & storage'),
              const SizedBox(height: AppTokens.space8),
              InfoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.cardPadding,
                  vertical: AppTokens.space4,
                ),
                child: Column(
                  children: [
                    SettingRow(
                      leadingIcon: Icons.backup_outlined,
                      title: 'Encrypted backup & restore',
                      subtitle: settings.lastBackupAt != null
                          ? 'Last backup: ${AppFormatters.formatIsoDate(settings.lastBackupAt)}'
                          : 'No backup yet',
                      showChevron: true,
                      onTap: () => context.push('/backup'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.folder_outlined,
                      title: 'Document vault storage',
                      subtitle: AppFormatters.formatBytes(vaultBytes),
                      showChevron: true,
                      onTap: () => context.push('/documents'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              // 4. HELP & ABOUT
              const SectionEyebrow('Help & about'),
              const SizedBox(height: AppTokens.space8),
              InfoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.cardPadding,
                  vertical: AppTokens.space4,
                ),
                child: Column(
                  children: [
                    SettingRow(
                      leadingIcon: Icons.menu_book_outlined,
                      title: 'Replay guide',
                      subtitle: 'View the 4-step welcome and Do/Don’t guide',
                      showChevron: true,
                      onTap: () => context.push('/onboarding?replay=true'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.apps_outlined,
                      title: 'Our Apps',
                      subtitle: 'Explore more apps from Samyukt',
                      showChevron: true,
                      onTap: () => context.push('/our-apps'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.share_outlined,
                      title: 'Share this app',
                      subtitle: 'Send LifeVault to family or friends',
                      showChevron: true,
                      onTap: () => ref.read(playEcosystemProvider).shareApp(),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.star_outline,
                      title: 'Rate Now',
                      subtitle: 'Open LifeVault on Google Play',
                      showChevron: true,
                      onTap: () => ref.read(playEcosystemProvider).rateNow(),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.info_outline,
                      title: 'App version',
                      subtitle:
                          ref
                              .watch(packageMetadataProvider)
                              .value
                              ?.formattedVersion ??
                          'Loading version...',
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
