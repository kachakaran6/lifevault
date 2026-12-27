import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../l10n/app_strings.dart';

/// Home screen: Hero Emergency card, offline search pill, getting-started checklist,
/// Saved people with blood-group badges & quick emergency tap, and live-count Quick access.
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
                Row(
                  children: [
                    IconBadge(
                      icon: Icons.emergency_outlined,
                      color: AppTokens.emergencyRed,
                      backgroundColor: AppTokens.emergencyRedContainerLight,
                    ),
                    const SizedBox(width: AppTokens.space12),
                    Expanded(
                      child: Text(
                        AppStrings.emergencyTipTitle,
                        style: Theme.of(ctx).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppTokens.space16),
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

  String _countLabel(int? count, String singular, String plural) {
    if (count == null) return 'View';
    if (count == 1) return '1 $singular';
    return '$count $plural';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);
    final settings = ref.watch(appSettingsProvider).value;
    final checklistAsync = ref.watch(gettingStartedProvider);
    final docsCount = ref.watch(documentsProvider).value?.length;
    final contactsCount = ref.watch(contactsProvider).value?.length;
    final doctorsCount = ref.watch(doctorsProvider).value?.length;
    final hospitalsCount = ref.watch(hospitalsProvider).value?.length;
    final insuranceCount = ref.watch(insuranceProvider).value?.length;
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final checklistStatus = checklistAsync.value;
    final showChecklist =
        checklistStatus != null &&
        !checklistStatus.dismissed &&
        !checklistStatus.allDone;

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
          // 1. Hero Emergency Mode trigger
          HeroEmergencyButton(
            onPressed: () => _openEmergencyMode(context, ref),
          ),
          const SizedBox(height: AppTokens.space12),

          // 2. Pill-shaped offline search trigger
          Material(
            color: theme.colorScheme.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppTokens.radiusXl),
              side: BorderSide(color: theme.colorScheme.outline, width: 1),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => context.push('/search'),
              child: ConstrainedBox(
                constraints: const BoxConstraints(
                  minHeight: AppTokens.minTouchTarget,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.space16,
                    vertical: AppTokens.space12,
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.search,
                        size: 22,
                        color: theme.colorScheme.primary,
                      ),
                      const SizedBox(width: AppTokens.space12),
                      Expanded(
                        child: Text(
                          'Search people, docs, doctors...',
                          style: theme.textTheme.bodyMedium,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.surfaceContainer,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                        ),
                        child: Text(
                          'Offline',
                          style: theme.textTheme.labelSmall?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),

          // 3. Gentle backup banner when checklist is hidden and no backup exists
          if (!showChecklist && settings?.lastBackupAt == null) ...[
            const SizedBox(height: AppTokens.space12),
            InfoCard(
              onTap: () => context.push('/backup'),
              backgroundColor: theme.colorScheme.primaryContainer.withValues(
                alpha: 0.45,
              ),
              borderColor: theme.colorScheme.primary.withValues(alpha: 0.35),
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.cardPadding,
                vertical: AppTokens.space12,
              ),
              child: Row(
                children: [
                  const IconBadge(
                    icon: Icons.backup_outlined,
                    size: 38,
                    iconSize: 20,
                  ),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          AppStrings.reminderNoBackup,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Create an encrypted copy to keep records safe',
                          style: theme.textTheme.labelSmall,
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right, color: theme.colorScheme.primary),
                ],
              ),
            ),
          ],

          // 4. Dismissible Getting-started checklist
          if (showChecklist) ...[
            const SizedBox(height: AppTokens.space16),
            _GettingStartedCard(
              status: checklistStatus,
              firstProfileId: profilesAsync.value?.firstOrNull?.id,
              onDismiss: () async {
                await ref.read(keyManagerProvider).setChecklistDismissed(true);
                ref.read(dataRevisionProvider.notifier).bump();
              },
            ),
          ],

          const SizedBox(height: AppTokens.sectionGap),

          // 5. Saved people section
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
                      Row(
                        children: [
                          const IconBadge(icon: Icons.person_add_outlined),
                          const SizedBox(width: AppTokens.space12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Add your first person',
                                  style: theme.textTheme.titleMedium,
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Save medical details for yourself or family.',
                                  style: theme.textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ],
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
                  final initial = p.name.trim().isNotEmpty
                      ? p.name.trim()[0].toUpperCase()
                      : '?';
                  return Padding(
                    padding: const EdgeInsets.only(bottom: AppTokens.cardGap),
                    child: ListCard(
                      onTap: () => context.push('/profiles/${p.id}'),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 23,
                            backgroundColor: theme.colorScheme.primaryContainer,
                            child: Text(
                              initial,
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
                                const SizedBox(height: 4),
                                Wrap(
                                  spacing: AppTokens.space8,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    Text(
                                      p.relationship ?? 'Saved profile',
                                      style: theme.textTheme.labelSmall,
                                    ),
                                    if (p.isBloodGroupKnown)
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              theme.colorScheme.errorContainer,
                                          borderRadius: BorderRadius.circular(
                                            AppTokens.radiusSm,
                                          ),
                                        ),
                                        child: Text(
                                          p.bloodGroup,
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w700,
                                            color: theme
                                                .colorScheme
                                                .onErrorContainer,
                                          ),
                                        ),
                                      ),
                                  ],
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

          // 6. Quick access — 2x3 equal tiles with tinted IconBadge + live count
          const SectionHeader(title: 'Quick access'),
          const SizedBox(height: AppTokens.space12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppTokens.cardGap,
            crossAxisSpacing: AppTokens.cardGap,
            childAspectRatio: 1.28,
            children: [
              TileButton(
                icon: Icons.folder_outlined,
                title: 'Documents',
                subtitle: _countLabel(docsCount, 'file', 'files'),
                onTap: () => context.push('/documents'),
              ),
              TileButton(
                icon: Icons.contact_phone_outlined,
                title: 'Contacts',
                subtitle: _countLabel(contactsCount, 'contact', 'contacts'),
                onTap: () => context.push('/contacts'),
              ),
              TileButton(
                icon: Icons.medical_services_outlined,
                title: 'Doctors',
                subtitle: _countLabel(doctorsCount, 'doctor', 'doctors'),
                onTap: () => context.push('/doctors'),
              ),
              TileButton(
                icon: Icons.local_hospital_outlined,
                title: 'Hospitals',
                subtitle: _countLabel(hospitalsCount, 'hospital', 'hospitals'),
                onTap: () => context.push('/hospitals'),
              ),
              TileButton(
                icon: Icons.health_and_safety_outlined,
                title: 'Insurance',
                subtitle: _countLabel(insuranceCount, 'policy', 'policies'),
                onTap: () => context.push('/insurance'),
              ),
              TileButton(
                icon: Icons.backup_outlined,
                title: 'Backup',
                subtitle: settings?.lastBackupAt != null
                    ? AppFormatters.formatIsoDate(settings!.lastBackupAt)
                    : 'Not backed up',
                onTap: () => context.push('/backup'),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.sectionGap),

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
                child: Row(
                  children: [
                    Flexible(
                      child: Text(
                        AppStrings.checklistTitle,
                        style: theme.textTheme.titleMedium,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    const SizedBox(width: AppTokens.space8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppTokens.space8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primaryContainer,
                        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                      ),
                      child: Text(
                        '${status.doneCount}/5',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onPrimaryContainer,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              TextButton(
                onPressed: onDismiss,
                child: const Text(AppStrings.checklistDismiss),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: status.doneCount / 5,
              minHeight: 8,
              backgroundColor: theme.colorScheme.surfaceContainer,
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
            title: '5. Create an encrypted backup',
            done: status.hasBackup,
            onTap: () => context.push('/backup'),
          ),
        ],
      ),
    );
  }
}
