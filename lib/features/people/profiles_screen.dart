import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Lists saved person profiles with archive toggle and emergency launch shortcuts.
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

    return Scaffold(
      appBar: AppBar(
        title: Text(_showArchived ? 'Archived profiles' : 'People'),
        actions: [
          TextButton.icon(
            onPressed: () => setState(() => _showArchived = !_showArchived),
            icon: Icon(
              _showArchived ? Icons.people_outline : Icons.archive_outlined,
              size: 18,
            ),
            label: Text(_showArchived ? 'Active' : 'Archived'),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/profiles/new'),
        icon: const Icon(Icons.person_add_outlined),
        label: const Text('Add person'),
      ),
      body: profilesAsync.when(
        loading: () => const LoadingStateView(),
        error: (e, _) => ErrorStateView(
          message: 'Could not load profiles.',
          onRetry: () => ref.read(dataRevisionProvider.notifier).bump(),
        ),
        data: (profiles) {
          if (profiles.isEmpty) {
            return EmptyStateView(
              icon: _showArchived
                  ? Icons.archive_outlined
                  : Icons.family_restroom_outlined,
              title: _showArchived
                  ? 'No archived profiles'
                  : 'No profiles added yet',
              message: _showArchived
                  ? 'Profiles you archive appear here and can be restored anytime.'
                  : 'Add yourself or authorised family members to build your offline emergency folder.',
              actionLabel: _showArchived ? null : 'Create first profile',
              onAction: _showArchived
                  ? null
                  : () => context.push('/profiles/new'),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.gutter,
              AppTokens.space16,
              AppTokens.gutter,
              96,
            ),
            itemCount: profiles.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.space12),
            itemBuilder: (ctx, i) {
              final p = profiles[i];
              return _ProfileCard(profile: p);
            },
          );
        },
      ),
    );
  }
}

class _ProfileCard extends StatelessWidget {
  const _ProfileCard({required this.profile});
  final PersonProfile profile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dob = profile.dob != null ? DateTime.tryParse(profile.dob!) : null;
    final age = AppFormatters.calculateAgeYears(dob) ?? profile.approximateAge;

    return SectionCard(
      onTap: () => context.push('/profiles/${profile.id}'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CircleAvatar(
                radius: 24,
                backgroundColor: theme.colorScheme.primaryContainer,
                child: Text(
                  profile.name.isNotEmpty
                      ? profile.name.trim()[0].toUpperCase()
                      : '?',
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 20,
                    color: theme.colorScheme.onPrimaryContainer,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(profile.name, style: theme.textTheme.titleMedium),
                    const SizedBox(height: 2),
                    Text(
                      [
                        if (profile.relationship != null) profile.relationship!,
                        if (age != null) '$age yrs',
                        'Updated ${AppFormatters.formatIsoDate(profile.updatedAt)}',
                      ].join(' • '),
                      style: theme.textTheme.bodyMedium,
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: [
              StatusChip(
                icon: Icons.bloodtype_outlined,
                label: profile.isBloodGroupKnown
                    ? profile.bloodGroup
                    : 'Blood: Unknown',
              ),
              StatusChip(
                icon: Icons.warning_amber_outlined,
                label: switch (profile.allergyStatus) {
                  AllergyStatus.confirmedNone => 'No known allergies',
                  AllergyStatus.hasAllergies => 'Has allergies',
                  AllergyStatus.unknown => 'Allergies: Not recorded',
                },
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton.icon(
              onPressed: () => context.push('/emergency/${profile.id}'),
              style: TextButton.styleFrom(
                foregroundColor: AppTokens.emergencyRed,
              ),
              icon: const Icon(Icons.emergency_outlined, size: 18),
              label: const Text('Emergency Mode'),
            ),
          ),
        ],
      ),
    );
  }
}
