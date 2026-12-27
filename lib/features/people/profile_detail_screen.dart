import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';
import '../medical/medical_records_section.dart';

/// Full profile detail screen with Emergency Mode shortcut and Deletion Impact Preview.
class ProfileDetailScreen extends ConsumerWidget {
  const ProfileDetailScreen({super.key, required this.profileId});

  final String profileId;

  Future<void> _toggleArchive(
    BuildContext context,
    WidgetRef ref,
    PersonProfile profile,
  ) async {
    await ref
        .read(repositoryProvider)
        .setProfileArchived(profile.id, !profile.archived);
    ref.read(dataRevisionProvider.notifier).bump();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            profile.archived ? 'Profile restored.' : 'Profile archived.',
          ),
        ),
      );
    }
  }

  Future<void> _confirmDelete(
    BuildContext context,
    WidgetRef ref,
    PersonProfile profile,
  ) async {
    final repo = ref.read(repositoryProvider);
    final impact = await repo.getProfileDeletionImpact(profile.id);
    if (!context.mounted) return;

    final confirmed = await showConfirmDestructiveDialog(
      context,
      title: 'Delete ${profile.name}?',
      message:
          'This will permanently remove this profile and all linked local records:\n'
          '• ${impact.conditionsCount} condition(s)\n'
          '• ${impact.allergiesCount} allergy record(s)\n'
          '• ${impact.medicationsCount} medication(s)\n'
          '• ${impact.eventsCount} surgery/treatment/note record(s)\n'
          '• ${impact.documentsCount} encrypted document(s)\n'
          '• ${impact.insuranceCount} insurance policy/policies\n\n'
          'This action cannot be undone unless you have an encrypted backup.',
      confirmLabel: 'Delete permanently',
    );
    if (!confirmed) return;

    await repo.deleteProfilePermanently(profile.id);
    ref.read(dataRevisionProvider.notifier).bump();
    if (context.mounted) {
      context.go('/profiles');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(profileDetailProvider(profileId));
    final theme = Theme.of(context);

    return profileAsync.when(
      loading: () => const Scaffold(body: LoadingStateView()),
      error: (e, _) => const Scaffold(
        appBar: AppTopBar(title: 'Profile'),
        body: ErrorStateView(message: 'Could not load profile details.'),
      ),
      data: (profile) {
        if (profile == null) {
          return const Scaffold(
            appBar: AppTopBar(title: 'Profile'),
            body: EmptyStateView(
              icon: Icons.person_off_outlined,
              title: 'Profile not found',
              message: 'It may have been deleted.',
            ),
          );
        }

        final dob = profile.dob != null
            ? DateTime.tryParse(profile.dob!)
            : null;
        final age =
            AppFormatters.calculateAgeYears(dob) ?? profile.approximateAge;
        final initial = profile.name.trim().isNotEmpty
            ? profile.name.trim()[0].toUpperCase()
            : '?';

        return Scaffold(
          appBar: AppTopBar(
            title: profile.name,
            actions: [
              IconButton(
                tooltip: 'Edit profile',
                onPressed: () => context.push('/profiles/${profile.id}/edit'),
                icon: const Icon(Icons.edit_outlined),
              ),
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'archive') {
                    _toggleArchive(context, ref, profile);
                  } else if (value == 'delete') {
                    _confirmDelete(context, ref, profile);
                  }
                },
                itemBuilder: (ctx) => [
                  PopupMenuItem(
                    value: 'archive',
                    child: Text(
                      profile.archived ? 'Restore profile' : 'Archive profile',
                    ),
                  ),
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete permanently'),
                  ),
                ],
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(AppTokens.screenPadding),
            children: [
              // Prominent Emergency Mode action
              HeroEmergencyButton(
                subtitle: 'Show emergency card for ${profile.name}',
                onPressed: () => context.push('/emergency/${profile.id}'),
              ),
              const SizedBox(height: AppTokens.space16),

              // Identity & Vitals Card
              InfoCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 26,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            initial,
                            style: TextStyle(
                              fontSize: 20,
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
                                style: theme.textTheme.titleLarge,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                profile.relationship ?? 'Saved profile',
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        if (profile.isBloodGroupKnown)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppTokens.space12,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(
                                AppTokens.radiusSm,
                              ),
                              border: Border.all(
                                color: AppTokens.emergencyRed.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            ),
                            child: Text(
                              profile.bloodGroup,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: theme.colorScheme.onErrorContainer,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),
                    StatusChip(
                      icon: Icons.schedule,
                      label:
                          'Updated ${AppFormatters.formatIsoDate(profile.updatedAt)}',
                    ),
                    const SizedBox(height: AppTokens.space12),
                    const Divider(),
                    const SizedBox(height: AppTokens.space8),
                    _KeyValueRow(
                      'Age / DOB',
                      dob != null
                          ? '${AppFormatters.formatDate(dob)}${age != null ? ' ($age yrs)' : ''}'
                          : (age != null
                                ? 'Approx. $age yrs (unconfirmed)'
                                : 'Not provided'),
                    ),
                    _KeyValueRow(
                      'Blood group',
                      profile.isBloodGroupKnown
                          ? '${profile.bloodGroup} (${profile.bloodGroupConfirmed ? 'confirmed' : 'user-entered'})'
                          : 'Unknown / Not tested',
                    ),
                    _KeyValueRow('Gender', profile.gender ?? 'Not provided'),
                    if (profile.heightCm != null || profile.weightKg != null)
                      _KeyValueRow(
                        'Height / Weight',
                        '${profile.heightCm != null ? '${(profile.heightCm! / 30.48).toStringAsFixed(1)} ft' : '—'} / ${profile.weightKg?.toString() ?? '—'} kg',
                      ),
                    if (profile.address != null && profile.address!.isNotEmpty)
                      _KeyValueRow('Address', profile.address!),
                    if (profile.notes != null && profile.notes!.isNotEmpty)
                      _KeyValueRow('Notes', profile.notes!),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              // Medical Summary (Conditions, Allergies, Medications, Events)
              MedicalRecordsSection(profile: profile),
              const SizedBox(height: AppTokens.space24),

              // Quick section links
              const SectionEyebrow('Linked folders'),
              const SizedBox(height: AppTokens.space8),
              InfoCard(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.cardPadding,
                  vertical: AppTokens.space4,
                ),
                child: Column(
                  children: [
                    SettingRow(
                      leadingIcon: Icons.folder_outlined,
                      title: 'Documents',
                      subtitle: 'Reports, prescriptions, imaging, IDs',
                      showChevron: true,
                      onTap: () =>
                          context.push('/documents?personId=${profile.id}'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.contact_phone_outlined,
                      title: 'Emergency contacts',
                      showChevron: true,
                      onTap: () => context.push('/contacts'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.medical_services_outlined,
                      title: 'Doctors',
                      showChevron: true,
                      onTap: () => context.push('/doctors'),
                    ),
                    const Divider(),
                    SettingRow(
                      leadingIcon: Icons.health_and_safety_outlined,
                      title: 'Insurance policies',
                      showChevron: true,
                      onTap: () =>
                          context.push('/insurance?personId=${profile.id}'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),
              const DisclaimerBanner(compact: true),
            ],
          ),
        );
      },
    );
  }
}

class _KeyValueRow extends StatelessWidget {
  const _KeyValueRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(
              value,
              style: Theme.of(
                context,
              ).textTheme.bodyLarge?.copyWith(fontWeight: FontWeight.w500),
            ),
          ),
        ],
      ),
    );
  }
}
