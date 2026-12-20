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

    return profileAsync.when(
      loading: () => const Scaffold(body: LoadingStateView()),
      error: (e, _) => Scaffold(
        appBar: AppBar(title: const Text('Profile')),
        body: const ErrorStateView(message: 'Could not load profile details.'),
      ),
      data: (profile) {
        if (profile == null) {
          return Scaffold(
            appBar: AppBar(title: const Text('Profile')),
            body: const EmptyStateView(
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

        return Scaffold(
          appBar: AppBar(
            title: Text(profile.name),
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
            padding: const EdgeInsets.all(AppTokens.gutter),
            children: [
              // Prominent Emergency Mode action
              SizedBox(
                height: AppTokens.emergencyButtonHeight,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTokens.emergencyRed,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => context.push('/emergency/${profile.id}'),
                  icon: const Icon(Icons.emergency_outlined),
                  label: const Text('Open Emergency Mode'),
                ),
              ),
              const SizedBox(height: AppTokens.space16),

              // Identity & Vitals Card
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Profile summary',
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        StatusChip(
                          icon: Icons.schedule,
                          label:
                              'Updated ${AppFormatters.formatIsoDate(profile.updatedAt)}',
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space12),
                    _KeyValueRow(
                      'Relationship',
                      profile.relationship ?? 'Not provided',
                    ),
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
                    if (profile.address != null)
                      _KeyValueRow('Address', profile.address!),
                    if (profile.notes != null)
                      _KeyValueRow('Notes', profile.notes!),
                  ],
                ),
              ),
              const SizedBox(height: AppTokens.space24),

              // Medical Summary (Conditions, Allergies, Medications, Events)
              MedicalRecordsSection(profile: profile),
              const SizedBox(height: AppTokens.space24),

              // Quick section links
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Linked folders',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: AppTokens.space8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.folder_outlined),
                      title: const Text('Documents'),
                      subtitle: const Text(
                        'Reports, prescriptions, imaging, IDs',
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () =>
                          context.push('/documents?personId=${profile.id}'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.contact_phone_outlined),
                      title: const Text('Emergency contacts'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/contacts'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.medical_services_outlined),
                      title: const Text('Doctors'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/doctors'),
                    ),
                    const Divider(),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.health_and_safety_outlined),
                      title: const Text('Insurance policies'),
                      trailing: const Icon(Icons.chevron_right),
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
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 118,
            child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
          ),
          Expanded(
            child: Text(value, style: Theme.of(context).textTheme.bodyLarge),
          ),
        ],
      ),
    );
  }
}
