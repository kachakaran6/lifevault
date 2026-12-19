import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Saved people list: flat clean cards, single add button when empty.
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

    return Scaffold(
      appBar: AppTopBar(
        title: _showArchived ? 'Archived people' : 'Saved people',
        actions: [
          const HelpIconButton(
            title: 'Saved people',
            help: AppStrings.helpProfiles,
          ),
          TextButton(
            onPressed: () => setState(() => _showArchived = !_showArchived),
            child: Text(_showArchived ? 'Active' : 'Archived'),
          ),
        ],
      ),
      floatingActionButton: (!_showArchived && hasItems)
          ? FloatingActionButton(
              tooltip: 'Add person',
              onPressed: () => context.push('/profiles/new'),
              child: const Icon(Icons.add),
            )
          : null,
      body: profilesAsync.when(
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
              AppTokens.space16,
              AppTokens.screenPadding,
              96,
            ),
            itemCount: profiles.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.cardGap),
            itemBuilder: (ctx, i) => _SimpleProfileCard(profile: profiles[i]),
          );
        },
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
    return ListCard(
      onTap: () => context.push('/profiles/${profile.id}'),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: theme.colorScheme.primaryContainer,
            child: Text(
              profile.name.trim().isNotEmpty
                  ? profile.name.trim()[0].toUpperCase()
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
                  profile.name,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  profile.relationship ??
                      (profile.isBloodGroupKnown
                          ? profile.bloodGroup
                          : 'Saved profile'),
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
