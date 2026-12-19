import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Home screen: Emergency Mode above the fold, profiles, quick links, calm local indicator.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: BrandLogo(horizontal: true, reversed: isDark, size: 30),
        actions: [
          IconButton(
            tooltip: 'Offline search',
            icon: const Icon(Icons.search),
            onPressed: () => context.push('/search'),
          ),
          IconButton(
            tooltip: 'Settings & Backup',
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => context.push('/settings'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(AppTokens.gutter),
        children: [
          // Prominent Emergency Mode CTA above the fold
          SizedBox(
            height: AppTokens.emergencyButtonHeight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: AppTokens.emergencyRed,
                foregroundColor: Colors.white,
                textStyle: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: () => context.push('/emergency'),
              icon: const Icon(Icons.emergency_outlined, size: 26),
              label: const Text('EMERGENCY MODE'),
            ),
          ),
          const SizedBox(height: AppTokens.space12),

          // Calm local-storage status indicator
          Row(
            children: [
              Icon(
                Icons.lock_outline,
                size: 16,
                color: theme.colorScheme.primary,
              ),
              const SizedBox(width: AppTokens.space4),
              Expanded(
                child: Text(
                  settings?.lastBackupAt != null
                      ? 'Stored encrypted on device • Last backup ${AppFormatters.formatIsoDate(settings!.lastBackupAt)}'
                      : 'Stored encrypted on device • No backup yet',
                  style: theme.textTheme.labelSmall,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space24),

          // Saved people section
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Saved people', style: theme.textTheme.titleLarge),
              TextButton.icon(
                onPressed: () => context.push('/profiles/new'),
                icon: const Icon(Icons.person_add_outlined, size: 18),
                label: const Text('Add'),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          profilesAsync.when(
            loading: () =>
                const LoadingStateView(message: 'Loading profiles...'),
            error: (_, _) =>
                const ErrorStateView(message: 'Could not load saved profiles.'),
            data: (profiles) {
              if (profiles.isEmpty) {
                return SectionCard(
                  onTap: () => context.push('/profiles/new'),
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_add_outlined,
                        size: 32,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Create your first profile',
                              style: theme.textTheme.titleMedium,
                            ),
                            Text(
                              'Add yourself or an authorised family member to get started.',
                              style: theme.textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                      const Icon(Icons.chevron_right),
                    ],
                  ),
                );
              }

              return Column(
                children: profiles.map((p) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.space12),
                    child: SectionCard(
                      onTap: () => context.push('/profiles/${p.id}'),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              p.name.trim()[0].toUpperCase(),
                              style: TextStyle(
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
                                ),
                                Text(
                                  [
                                    p.isBloodGroupKnown
                                        ? p.bloodGroup
                                        : 'Blood: Unknown',
                                    if (p.allergyStatus ==
                                        AllergyStatus.unknown)
                                      'Allergies not set',
                                    'Updated ${AppFormatters.formatIsoDate(p.updatedAt)}',
                                  ].join(' • '),
                                  style: theme.textTheme.bodyMedium,
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            tooltip: 'Open Emergency Mode for ${p.name}',
                            icon: const Icon(
                              Icons.emergency_outlined,
                              color: AppTokens.emergencyRed,
                            ),
                            onPressed: () => context.push('/emergency/${p.id}'),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              );
            },
          ),
          const SizedBox(height: AppTokens.space24),

          // Quick Links Grid
          Text('Quick access', style: theme.textTheme.titleLarge),
          const SizedBox(height: AppTokens.space12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppTokens.space12,
            crossAxisSpacing: AppTokens.space12,
            childAspectRatio: 1.55,
            children: [
              _QuickLinkCard(
                icon: Icons.folder_outlined,
                label: 'Documents',
                subtitle: 'Encrypted vault',
                onTap: () => context.push('/documents'),
              ),
              _QuickLinkCard(
                icon: Icons.contact_phone_outlined,
                label: 'Contacts',
                subtitle: 'Call & SMS handoff',
                onTap: () => context.push('/contacts'),
              ),
              _QuickLinkCard(
                icon: Icons.medical_services_outlined,
                label: 'Doctors',
                subtitle: 'Saved clinics',
                onTap: () => context.push('/doctors'),
              ),
              _QuickLinkCard(
                icon: Icons.local_hospital_outlined,
                label: 'Hospitals',
                subtitle: 'Offline directory',
                onTap: () => context.push('/hospitals'),
              ),
              _QuickLinkCard(
                icon: Icons.health_and_safety_outlined,
                label: 'Insurance',
                subtitle: 'Policies & helplines',
                onTap: () => context.push('/insurance'),
              ),
              _QuickLinkCard(
                icon: Icons.backup_outlined,
                label: 'Backup',
                subtitle: 'Encrypted export',
                onTap: () => context.push('/backup'),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space24),
          const DisclaimerBanner(compact: true),
        ],
      ),
    );
  }
}

class _QuickLinkCard extends StatelessWidget {
  const _QuickLinkCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SectionCard(
      onTap: onTap,
      padding: const EdgeInsets.all(AppTokens.space12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 24, color: theme.colorScheme.primary),
          const SizedBox(height: AppTokens.space8),
          Text(label, style: theme.textTheme.titleMedium),
          Text(
            subtitle,
            style: theme.textTheme.labelSmall,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
