import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../l10n/app_strings.dart';

/// Home screen: Hero Emergency button, gentle reminder chips,
/// dismissible Getting-started checklist, Saved people, 6 Quick access tiles.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  Future<void> _openEmergencyMode(BuildContext context, WidgetRef ref) async {
    final keyManager = ref.read(keyManagerProvider);
    final shown = await keyManager.isEmergencyTipShown();
    if (!shown && context.mounted) {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space8,
              AppTokens.screenPadding,
              AppTokens.space24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  AppStrings.emergencyTipTitle,
                  style: Theme.of(ctx).textTheme.titleLarge,
                ),
                const SizedBox(height: AppTokens.space12),
                Text(
                  AppStrings.emergencyTipBody,
                  style: Theme.of(ctx).textTheme.bodyLarge,
                ),
                const SizedBox(height: AppTokens.space20),
                PrimaryButton(
                  label: AppStrings.emergencyTipCta,
                  backgroundColor: AppTokens.emergencyRed,
                  foregroundColor: Colors.white,
                  onPressed: () => Navigator.of(ctx).pop(),
                ),
              ],
            ),
          ),
        ),
      );
      await keyManager.setEmergencyTipShown();
    }
    if (context.mounted) {
      context.push('/emergency');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final checklistAsync = ref.watch(gettingStartedProvider);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppTopBar(
        automaticallyImplyLeading: false,
        title: AppConfig.appName,
        titleWidget: BrandLogo(horizontal: true, reversed: isDark, size: 30),
        actions: [
          const HelpIconButton(
            title: AppConfig.appName,
            help: AppStrings.helpHome,
          ),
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
            onPressed: () => _openEmergencyMode(context, ref),
          ),
          const SizedBox(height: AppTokens.space12),

          // Gentle, non-blocking reminder chips
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              if (settings?.lastBackupAt == null)
                ActionChip(
                  avatar: Icon(
                    Icons.backup_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  label: const Text(AppStrings.reminderNoBackup),
                  onPressed: () => context.push('/backup'),
                ),
              if (settings != null && !settings.appLockEnabled)
                ActionChip(
                  avatar: Icon(
                    Icons.lock_open_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  label: const Text(AppStrings.reminderPinOff),
                  onPressed: () => context.push('/settings'),
                ),
            ],
          ),

          // Dismissible Getting-started checklist (hidden once dismissed or all 6 done)
          if (checklistAsync.value case final status?
              when !status.dismissed && !status.allDone) ...[
            const SizedBox(height: AppTokens.space16),
            _GettingStartedCard(
              status: status,
              firstProfileId: profilesAsync.value?.firstOrNull?.id,
              onDismiss: () async {
                await ref.read(keyManagerProvider).setChecklistDismissed(true);
                ref.read(dataRevisionProvider.notifier).bump();
              },
            ),
          ],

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

          // Subtle footer text
          const DisclaimerBanner(compact: true),
        ],
      ),
    );
  }
}

class _GettingStartedCard extends StatelessWidget {
  const _GettingStartedCard({
    required this.status,
    required this.firstProfileId,
    required this.onDismiss,
  });

  final GettingStartedStatus status;
  final String? firstProfileId;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InfoCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  AppStrings.checklistTitle,
                  style: theme.textTheme.titleMedium,
                ),
              ),
              Text(
                '${status.doneCount} of 6 done',
                style: theme.textTheme.labelSmall,
              ),
              TextButton(
                onPressed: onDismiss,
                child: const Text(AppStrings.checklistDismiss),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space4),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: status.doneCount / 6,
              minHeight: 6,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          ChecklistTile(
            title: '1. Create your first profile',
            done: status.hasProfile,
            onTap: () => context.push('/profiles/new'),
          ),
          ChecklistTile(
            title: '2. Add an emergency contact',
            done: status.hasContact,
            onTap: () => context.push('/contacts'),
          ),
          ChecklistTile(
            title: '3. Add allergies, conditions and medicines',
            done: status.hasMedicalDetails,
            onTap: () => context.push(
              firstProfileId != null
                  ? '/profiles/$firstProfileId'
                  : '/profiles/new',
            ),
          ),
          ChecklistTile(
            title: '4. Save a preferred hospital',
            done: status.hasHospital,
            onTap: () => context.push('/hospitals'),
          ),
          ChecklistTile(
            title: '5. Turn on PIN lock',
            done: status.hasPinLock,
            onTap: () => context.push('/settings'),
          ),
          ChecklistTile(
            title: '6. Create an encrypted backup',
            done: status.hasBackup,
            onTap: () => context.push('/backup'),
          ),
        ],
      ),
    );
  }
}
