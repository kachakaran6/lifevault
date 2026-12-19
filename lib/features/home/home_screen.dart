import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';

/// Simplified Home screen: hero Emergency button, calm status line,
/// clean people cards, 6 icon+title quick-access tiles, plain footer disclaimer.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppTopBar(
        automaticallyImplyLeading: false,
        title: AppConfig.appName,
        titleWidget: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            BrandLogo(reversed: isDark, size: 30),
            const SizedBox(width: AppTokens.space8),
            Text(AppConfig.appName, style: theme.textTheme.titleLarge),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Settings',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.screenPadding),
        children: [
          // Hero 72dp red Emergency Mode CTA
          PrimaryButton(
            label: 'EMERGENCY MODE',
            icon: Icons.emergency_outlined,
            height: AppTokens.emergencyButtonHeight,
            backgroundColor: AppTokens.emergencyRed,
            foregroundColor: Colors.white,
            onPressed: () => context.push('/emergency'),
          ),
          const SizedBox(height: AppTokens.space12),

          // Single calm status line with tappable backup link (no banner)
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 6,
            children: [
              Icon(
                Icons.lock_outline,
                size: 16,
                color: theme.colorScheme.onSurfaceVariant,
              ),
              Text(
                'Encrypted on this device',
                style: theme.textTheme.labelSmall,
              ),
              Text('·', style: theme.textTheme.labelSmall),
              InkWell(
                onTap: () => context.push('/backup'),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    settings?.lastBackupAt != null
                        ? 'Backup ${AppFormatters.formatIsoDate(settings!.lastBackupAt)}'
                        : 'No backup yet',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space16),

          // Simple search row
          InfoCard(
            onTap: () => context.push('/search'),
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space12,
            ),
            child: Row(
              children: [
                Icon(
                  Icons.search,
                  size: 22,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    'Search offline',
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.sectionGap),

          // Saved people section
          SectionHeader(
            title: 'Saved people',
            actionLabel: profilesAsync.value?.isNotEmpty == true ? 'Add' : null,
            onAction: () => context.push('/profiles/new'),
          ),
          const SizedBox(height: AppTokens.space12),
          profilesAsync.when(
            loading: () => const LoadingStateView(message: 'Loading...'),
            error: (_, _) =>
                const ErrorStateView(message: 'Could not load saved people.'),
            data: (profiles) {
              if (profiles.isEmpty) {
                return InfoCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Add your first person',
                        style: theme.textTheme.titleMedium,
                      ),
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        'Save medical details for yourself or a family member.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: AppTokens.space16),
                      PrimaryButton(
                        label: 'Add person',
                        icon: Icons.person_add_outlined,
                        onPressed: () => context.push('/profiles/new'),
                      ),
                    ],
                  ),
                );
              }

              return Column(
                children: profiles.map((p) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.cardGap),
                    child: ListCard(
                      onTap: () => context.push('/profiles/${p.id}'),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 24,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              p.name.trim().isNotEmpty
                                  ? p.name.trim()[0].toUpperCase()
                                  : '?',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: theme.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  p.name,
                                  style: theme.textTheme.titleMedium,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  p.relationship ?? 'Saved profile',
                                  style: theme.textTheme.labelSmall,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          Icon(
                            Icons.chevron_right,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: AppTokens.sectionGap),

          // Quick access — 2x3 equal tiles with icon + title ONLY
          const SectionHeader(title: 'Quick access'),
          const SizedBox(height: AppTokens.space12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppTokens.cardGap,
            crossAxisSpacing: AppTokens.cardGap,
            childAspectRatio: 1.45,
            children: [
              TileButton(
                icon: Icons.folder_outlined,
                title: 'Documents',
                onTap: () => context.push('/documents'),
              ),
              TileButton(
                icon: Icons.contact_phone_outlined,
                title: 'Contacts',
                onTap: () => context.push('/contacts'),
              ),
              TileButton(
                icon: Icons.medical_services_outlined,
                title: 'Doctors',
                onTap: () => context.push('/doctors'),
              ),
              TileButton(
                icon: Icons.local_hospital_outlined,
                title: 'Hospitals',
                onTap: () => context.push('/hospitals'),
              ),
              TileButton(
                icon: Icons.health_and_safety_outlined,
                title: 'Insurance',
                onTap: () => context.push('/insurance'),
              ),
              TileButton(
                icon: Icons.backup_outlined,
                title: 'Backup',
                onTap: () => context.push('/backup'),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sectionGap),

          // Subtle grey footer text (no yellow box)
          const DisclaimerBanner(compact: true),
        ],
      ),
    );
  }
}
