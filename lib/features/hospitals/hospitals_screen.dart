import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Offline saved hospitals directory: plain 1-line note, single CTA when empty.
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
    final latCtrl = TextEditingController(
      text: existing?.latitude?.toString() ?? '',
    );
    final lngCtrl = TextEditingController(
      text: existing?.longitude?.toString() ?? '',
    );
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
                decoration: const InputDecoration(labelText: 'Area'),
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
                  labelText: 'Facilities (e.g. ICU, trauma)',
                ),
              ),
              const SizedBox(height: AppTokens.space12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: latCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Latitude (opt.)',
                      ),
                    ),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Expanded(
                    child: TextField(
                      controller: lngCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                        signed: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Longitude (opt.)',
                      ),
                    ),
                  ),
                ],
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
              latitude: double.tryParse(latCtrl.text.trim()),
              longitude: double.tryParse(lngCtrl.text.trim()),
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
    final hasItems = hospitalsAsync.value?.isNotEmpty == true;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Hospitals',
        actions: [
          HelpIconButton(title: 'Hospitals', help: AppStrings.helpHospitals),
        ],
      ),
      floatingActionButton: hasItems
          ? FloatingActionButton(
              tooltip: 'Add hospital',
              onPressed: () => _showHospitalDialog(context, ref),
              child: const Icon(Icons.add),
            )
          : null,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space12,
              AppTokens.screenPadding,
              0,
            ),
            child: Text(
              'Offline directory. No live bed, traffic, or distance data.',
              style: Theme.of(context).textTheme.labelSmall,
            ),
          ),
          Expanded(
            child: hospitalsAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) =>
                  const ErrorStateView(message: 'Could not load hospitals.'),
              data: (hospitals) {
                if (hospitals.isEmpty) {
                  return EmptyState(
                    icon: Icons.local_hospital_outlined,
                    title: 'No hospitals saved yet',
                    message:
                        '${AppStrings.helpHospitals.what}\n${AppStrings.helpHospitals.add}',
                    actionLabel: 'Add hospital',
                    onAction: () => _showHospitalDialog(context, ref),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.screenPadding,
                    AppTokens.space16,
                    AppTokens.screenPadding,
                    96,
                  ),
                  itemCount: hospitals.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.cardGap),
                  itemBuilder: (ctx, i) {
                    final h = hospitals[i];
                    final callPhone = h.emergencyPhone ?? h.phone;
                    return ListCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  h.name,
                                  style: Theme.of(
                                    context,
                                  ).textTheme.titleMedium,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _showHospitalDialog(
                                  context,
                                  ref,
                                  existing: h,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete',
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
                          if (callPhone != null)
                            SelectableText(
                              callPhone,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          if (h.address != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              h.address!,
                              style: Theme.of(context).textTheme.labelSmall,
                            ),
                          ],
                          const SizedBox(height: 2),
                          Text(
                            'Checked ${AppFormatters.formatIsoDate(h.lastVerifiedAt)}',
                            style: Theme.of(context).textTheme.labelSmall,
                          ),
                          const SizedBox(height: AppTokens.space12),
                          Row(
                            children: [
                              if (callPhone != null)
                                Expanded(
                                  child: PrimaryButton(
                                    label: 'Call',
                                    icon: Icons.call_outlined,
                                    height: AppTokens.minTouchTarget,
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
                                  ),
                                ),
                              if (callPhone != null &&
                                  (h.address != null ||
                                      (h.latitude != null &&
                                          h.longitude != null)))
                                const SizedBox(width: AppTokens.space8),
                              if (h.address != null ||
                                  (h.latitude != null && h.longitude != null))
                                Expanded(
                                  child: SecondaryButton(
                                    label: 'Maps',
                                    icon: Icons.map_outlined,
                                    height: AppTokens.minTouchTarget,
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
                                  ),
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
