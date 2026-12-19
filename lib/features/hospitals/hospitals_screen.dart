import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Offline saved healthcare facilities directory (PRD §Hospitals).
class HospitalsScreen extends ConsumerWidget {
  const HospitalsScreen({super.key});
  static const _uuid = Uuid();

  Future<void> _showHospitalDialog(
    BuildContext context,
    WidgetRef ref, {
    Hospital? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final areaCtrl = TextEditingController(text: existing?.area ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final emgCtrl = TextEditingController(text: existing?.emergencyPhone ?? '');
    final facCtrl = TextEditingController(text: existing?.facilities ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(existing == null ? 'Add hospital' : 'Edit hospital'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Hospital name *'),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: areaCtrl,
                decoration: const InputDecoration(
                  labelText: 'Area / neighbourhood',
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
                controller: emgCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Emergency phone'),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'General phone'),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: facCtrl,
                decoration: const InputDecoration(
                  labelText: 'User-noted facilities (e.g. ICU, trauma)',
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              TextField(
                controller: notesCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Notes'),
              ),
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
    );

    if (saved == true) {
      final now = DateTime.now().toUtc().toIso8601String();
      await ref
          .read(repositoryProvider)
          .saveHospital(
            Hospital(
              id: existing?.id ?? _uuid.v4(),
              name: nameCtrl.text.trim(),
              area: areaCtrl.text.trim().isEmpty ? null : areaCtrl.text.trim(),
              address: addrCtrl.text.trim().isEmpty
                  ? null
                  : addrCtrl.text.trim(),
              phone: phoneCtrl.text.trim().isEmpty
                  ? null
                  : phoneCtrl.text.trim(),
              emergencyPhone: emgCtrl.text.trim().isEmpty
                  ? null
                  : emgCtrl.text.trim(),
              facilities: facCtrl.text.trim().isEmpty
                  ? null
                  : facCtrl.text.trim(),
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              lastVerifiedAt: now,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hospitalsAsync = ref.watch(hospitalsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Saved hospitals')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showHospitalDialog(context, ref),
        icon: const Icon(Icons.local_hospital_outlined),
        label: const Text('Add hospital'),
      ),
      body: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(
              AppTokens.gutter,
              AppTokens.space12,
              AppTokens.gutter,
              0,
            ),
            child: DisclaimerBanner(
              compact: true,
              text:
                  'Offline saved directory. LifeVault does not show live bed '
                  'availability, distance, traffic, or emergency department status.',
            ),
          ),
          Expanded(
            child: hospitalsAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) =>
                  const ErrorStateView(message: 'Could not load hospitals.'),
              data: (hospitals) {
                if (hospitals.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.local_hospital_outlined,
                    title: 'No hospitals saved yet',
                    message:
                        'Add preferred nearby hospitals, emergency numbers, and addresses for offline access.',
                    actionLabel: 'Add hospital',
                    onAction: () => _showHospitalDialog(context, ref),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.gutter,
                    AppTokens.space16,
                    AppTokens.gutter,
                    96,
                  ),
                  itemCount: hospitals.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.space12),
                  itemBuilder: (ctx, i) {
                    final h = hospitals[i];
                    final callPhone = h.emergencyPhone ?? h.phone;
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
                                      h.name,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    if (h.area != null)
                                      Text(
                                        h.area!,
                                        style: Theme.of(
                                          context,
                                        ).textTheme.bodyMedium,
                                      ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit hospital',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _showHospitalDialog(
                                  context,
                                  ref,
                                  existing: h,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete hospital',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  final ok = await showConfirmDestructiveDialog(
                                    context,
                                    title: 'Delete ${h.name}?',
                                    message: 'Remove this saved hospital?',
                                  );
                                  if (ok) {
                                    await ref
                                        .read(repositoryProvider)
                                        .deleteHospital(h.id);
                                    ref
                                        .read(dataRevisionProvider.notifier)
                                        .bump();
                                  }
                                },
                              ),
                            ],
                          ),
                          if (h.address != null) ...[
                            const SizedBox(height: AppTokens.space4),
                            Text(h.address!),
                          ],
                          if (h.facilities != null) ...[
                            const SizedBox(height: AppTokens.space4),
                            Text(
                              'Facilities: ${h.facilities}',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                          const SizedBox(height: AppTokens.space4),
                          Text(
                            'Last checked: ${AppFormatters.formatIsoDate(h.lastVerifiedAt)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(height: AppTokens.space12),
                          Wrap(
                            spacing: AppTokens.space8,
                            children: [
                              if (callPhone != null)
                                FilledButton.tonalIcon(
                                  onPressed: () async {
                                    final res = await OsHandoff.dialPhone(
                                      callPhone,
                                    );
                                    if (context.mounted) {
                                      OsHandoff.showResultSnackBar(
                                        context,
                                        res,
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.call_outlined,
                                    size: 18,
                                  ),
                                  label: Text(
                                    h.emergencyPhone != null
                                        ? 'Call emergency'
                                        : 'Call',
                                  ),
                                ),
                              if (h.address != null ||
                                  (h.latitude != null && h.longitude != null))
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final res = await OsHandoff.openMaps(
                                      label: h.name,
                                      address: h.address,
                                      latitude: h.latitude,
                                      longitude: h.longitude,
                                    );
                                    if (context.mounted) {
                                      OsHandoff.showResultSnackBar(
                                        context,
                                        res,
                                      );
                                    }
                                  },
                                  icon: const Icon(
                                    Icons.map_outlined,
                                    size: 18,
                                  ),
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
          ),
        ],
      ),
    );
  }
}
