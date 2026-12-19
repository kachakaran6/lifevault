import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Saved Doctors directory: uniform layout, single CTA when empty.
class DoctorsScreen extends ConsumerWidget {
  const DoctorsScreen({super.key});
  static const _uuid = Uuid();

  Future<void> _showDoctorDialog(
    BuildContext context,
    WidgetRef ref, {
    Doctor? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final specCtrl = TextEditingController(text: existing?.specialty ?? '');
    final clinicCtrl = TextEditingController(text: existing?.clinic ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final altPhoneCtrl = TextEditingController(
      text: existing?.alternatePhone ?? '',
    );
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var isPrimary = false;

    final profiles = ref.read(profilesProvider).value ?? [];
    final existingLinks = existing != null
        ? await ref
              .read(repositoryProvider)
              .getLinkedPersonIdsForDoctor(existing.id)
        : profiles.map((p) => p.id).toList();
    final selectedPersonIds = existingLinks.toSet();

    if (!context.mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add doctor' : 'Edit doctor'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Doctor name *'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: specCtrl,
                  decoration: const InputDecoration(labelText: 'Specialty'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: clinicCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Clinic / hospital',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: altPhoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Alternate phone',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: addrCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                CheckboxListTile(
                  value: isPrimary,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Mark as primary doctor'),
                  onChanged: (v) => setState(() => isPrimary = v ?? false),
                ),
                if (profiles.isNotEmpty) ...[
                  const Text('Link to profiles:'),
                  ...profiles.map(
                    (p) => CheckboxListTile(
                      value: selectedPersonIds.contains(p.id),
                      contentPadding: EdgeInsets.zero,
                      title: Text(p.name),
                      onChanged: (checked) => setState(() {
                        if (checked == true) {
                          selectedPersonIds.add(p.id);
                        } else {
                          selectedPersonIds.remove(p.id);
                        }
                      }),
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (nameCtrl.text.trim().isEmpty) return;
                Navigator.of(ctx).pop(true);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true) {
      final now = DateTime.now().toUtc().toIso8601String();
      await ref
          .read(repositoryProvider)
          .saveDoctor(
            Doctor(
              id: existing?.id ?? _uuid.v4(),
              name: nameCtrl.text.trim(),
              specialty: specCtrl.text.trim().isEmpty
                  ? null
                  : specCtrl.text.trim(),
              clinic: clinicCtrl.text.trim().isEmpty
                  ? null
                  : clinicCtrl.text.trim(),
              phone: phoneCtrl.text.trim().isEmpty
                  ? null
                  : phoneCtrl.text.trim(),
              alternatePhone: altPhoneCtrl.text.trim().isEmpty
                  ? null
                  : altPhoneCtrl.text.trim(),
              address: addrCtrl.text.trim().isEmpty
                  ? null
                  : addrCtrl.text.trim(),
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
            linkedPersonIds: selectedPersonIds.toList(),
            isPrimary: isPrimary,
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final doctorsAsync = ref.watch(doctorsProvider);
    final hasItems = doctorsAsync.value?.isNotEmpty == true;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Doctors',
        actions: [
          HelpIconButton(title: 'Doctors', help: AppStrings.helpDoctors),
        ],
      ),
      floatingActionButton: hasItems
          ? FloatingActionButton(
              tooltip: 'Add doctor',
              onPressed: () => _showDoctorDialog(context, ref),
              child: const Icon(Icons.add),
            )
          : null,
      body: doctorsAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'Could not load doctors.'),
        data: (doctors) {
          if (doctors.isEmpty) {
            return EmptyState(
              icon: Icons.medical_services_outlined,
              title: 'No doctors saved yet',
              message:
                  '${AppStrings.helpDoctors.what}\n${AppStrings.helpDoctors.add}',
              actionLabel: 'Add doctor',
              onAction: () => _showDoctorDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space16,
              AppTokens.screenPadding,
              96,
            ),
            itemCount: doctors.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.cardGap),
            itemBuilder: (ctx, i) {
              final d = doctors[i];
              return ListCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                d.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              if (d.specialty != null || d.clinic != null)
                                Text(
                                  [
                                    if (d.specialty != null) d.specialty!,
                                    if (d.clinic != null) d.clinic!,
                                  ].join(' · '),
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showDoctorDialog(context, ref, existing: d),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await showConfirmDestructiveDialog(
                              context,
                              title: 'Delete ${d.name}?',
                              message: 'Remove this doctor?',
                            );
                            if (ok) {
                              await ref
                                  .read(repositoryProvider)
                                  .deleteDoctor(d.id);
                              ref.read(dataRevisionProvider.notifier).bump();
                            }
                          },
                        ),
                      ],
                    ),
                    if (d.phone != null) ...[
                      const SizedBox(height: AppTokens.space4),
                      SelectableText(
                        d.phone!,
                        style: Theme.of(context).textTheme.bodyLarge,
                      ),
                    ],
                    if (d.address != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        d.address!,
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                    ],
                    if (d.phone != null || d.address != null) ...[
                      const SizedBox(height: AppTokens.space12),
                      Row(
                        children: [
                          if (d.phone != null)
                            Expanded(
                              child: PrimaryButton(
                                label: 'Call',
                                icon: Icons.call_outlined,
                                height: AppTokens.minTouchTarget,
                                onPressed: () async {
                                  final res = await OsHandoff.dialPhone(
                                    d.phone!,
                                  );
                                  if (context.mounted) {
                                    OsHandoff.showResultSnackBar(context, res);
                                  }
                                },
                              ),
                            ),
                          if (d.phone != null && d.address != null)
                            const SizedBox(width: AppTokens.space8),
                          if (d.address != null)
                            Expanded(
                              child: SecondaryButton(
                                label: 'Maps',
                                icon: Icons.map_outlined,
                                height: AppTokens.minTouchTarget,
                                onPressed: () async {
                                  final res = await OsHandoff.openMaps(
                                    label: d.clinic ?? d.name,
                                    address: d.address,
                                  );
                                  if (context.mounted) {
                                    OsHandoff.showResultSnackBar(context, res);
                                  }
                                },
                              ),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
