import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Saved Doctors CRUD with profile links, primary flag, and call/map handoffs.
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
    return Scaffold(
      appBar: AppBar(title: const Text('Doctors')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showDoctorDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add doctor'),
      ),
      body: doctorsAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'Could not load doctors.'),
        data: (doctors) {
          if (doctors.isEmpty) {
            return EmptyStateView(
              icon: Icons.medical_services_outlined,
              title: 'No doctors saved yet',
              message:
                  'Save your family’s doctors and clinics for quick offline reference.',
              actionLabel: 'Add doctor',
              onAction: () => _showDoctorDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.gutter,
              AppTokens.space16,
              AppTokens.gutter,
              96,
            ),
            itemCount: doctors.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.space12),
            itemBuilder: (ctx, i) {
              final d = doctors[i];
              return SectionCard(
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
                              Text(
                                [
                                  if (d.specialty != null) d.specialty!,
                                  if (d.clinic != null) d.clinic!,
                                ].join(' • '),
                                style: Theme.of(context).textTheme.bodyMedium,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit doctor',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showDoctorDialog(context, ref, existing: d),
                        ),
                        IconButton(
                          tooltip: 'Delete doctor',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await showConfirmDestructiveDialog(
                              context,
                              title: 'Delete ${d.name}?',
                              message:
                                  'Remove this doctor from your directory?',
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
                      SelectableText(d.phone!),
                    ],
                    if (d.address != null) ...[
                      const SizedBox(height: AppTokens.space4),
                      Text(
                        d.address!,
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                    ],
                    const SizedBox(height: AppTokens.space12),
                    Wrap(
                      spacing: AppTokens.space8,
                      children: [
                        if (d.phone != null)
                          FilledButton.tonalIcon(
                            onPressed: () async {
                              final res = await OsHandoff.dialPhone(d.phone!);
                              if (context.mounted) {
                                OsHandoff.showResultSnackBar(context, res);
                              }
                            },
                            icon: const Icon(Icons.call_outlined, size: 18),
                            label: const Text('Call'),
                          ),
                        if (d.address != null)
                          OutlinedButton.icon(
                            onPressed: () async {
                              final res = await OsHandoff.openMaps(
                                label: d.clinic ?? d.name,
                                address: d.address,
                              );
                              if (context.mounted) {
                                OsHandoff.showResultSnackBar(context, res);
                              }
                            },
                            icon: const Icon(Icons.map_outlined, size: 18),
                            label: const Text('Maps'),
                          ),
                      ],
                    ),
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
