import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Saved people list: segmented Active/Archived switcher, blood-group badges, single CTA when empty.
class ProfilesScreen extends ConsumerStatefulWidget {
  const ProfilesScreen({super.key});

  @override
  ConsumerState<ProfilesScreen> createState() => _ProfilesScreenState();
}

class _ProfilesScreenState extends ConsumerState<ProfilesScreen> {
  bool _showArchived = false;

  @override
  Widget build(BuildContext context) {
    final profilesAsync = _showArchived
        ? ref.watch(archivedProfilesProvider)
        : ref.watch(profilesProvider);
    final hasItems = profilesAsync.value?.isNotEmpty == true;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Saved people',
        actions: [
          HelpIconButton(title: 'Saved people', help: AppStrings.helpProfiles),
        ],
      ),
      floatingActionButton: (!_showArchived && hasItems)
          ? FloatingActionButton(
              tooltip: 'Add person',
              onPressed: () => context.push('/profiles/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space12,
              AppTokens.screenPadding,
              AppTokens.space4,
            ),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                border: Border.all(color: theme.colorScheme.outline),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _TabPill(
                      label: 'Active',
                      selected: !_showArchived,
                      onTap: () => setState(() => _showArchived = false),
                    ),
                  ),
                  Expanded(
                    child: _TabPill(
                      label: 'Archived',
                      selected: _showArchived,
                      onTap: () => setState(() => _showArchived = true),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(
            child: profilesAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) => ErrorStateView(
                message: 'Could not load profiles.',
                onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
              ),
              data: (profiles) {
                if (profiles.isEmpty) {
                  return EmptyState(
                    icon: _showArchived
                        ? Icons.archive_outlined
                        : Icons.family_restroom_outlined,
                    title: _showArchived
                        ? 'No archived people'
                        : 'No people added yet',
                    message: _showArchived
                        ? 'Archived profiles appear here.'
                        : 'Add yourself or a family member to get started.',
                    actionLabel: _showArchived ? null : 'Add person',
                    onAction: _showArchived
                        ? null
                        : () => context.push('/profiles/new'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.screenPadding,
                    AppTokens.space12,
                    AppTokens.screenPadding,
                    96,
                  ),
                  itemCount: profiles.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.cardGap),
                  itemBuilder: (ctx, i) =>
                      _SimpleProfileCard(profile: profiles[i]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      onTap: onTap,
      child: Container(
        height: 42,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? scheme.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: selected ? scheme.onPrimary : scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class _SimpleProfileCard extends StatelessWidget {
  const _SimpleProfileCard({required this.profile});
  final PersonProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final initial = profile.name.trim().isNotEmpty
        ? profile.name.trim()[0].toUpperCase()
        : '?';

    return ListCard(
      onTap: () => context.push('/profiles/${profile.id}'),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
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
                  profile.name,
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
                      profile.relationship ?? 'Saved profile',
                      style: theme.textTheme.labelSmall,
                    ),
                    if (profile.isBloodGroupKnown)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: theme.colorScheme.errorContainer,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                        ),
                        child: Text(
                          profile.bloodGroup,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: theme.colorScheme.onErrorContainer,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  'Updated ${AppFormatters.formatIsoDate(profile.updatedAt)}',
                  style: theme.textTheme.labelSmall,
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Emergency Mode',
            icon: const Icon(
              Icons.emergency_outlined,
              color: AppTokens.emergencyRed,
            ),
            onPressed: () => context.push('/emergency/${profile.id}'),
          ),
        ],
      ),
    );
  }
}
