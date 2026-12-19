import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Complete medical summary section embedded inside a profile detail screen (Phase 4).
class MedicalRecordsSection extends ConsumerWidget {
  const MedicalRecordsSection({super.key, required this.profile});

  final PersonProfile profile;
  static const _uuid = Uuid();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allergies = ref.watch(allergiesProvider(profile.id)).value ?? [];
    final conditions = ref.watch(conditionsProvider(profile.id)).value ?? [];
    final meds = ref.watch(medicationsProvider(profile.id)).value ?? [];
    final events = ref.watch(medicalEventsProvider(profile.id)).value ?? [];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. ALLERGIES
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.warning_amber_outlined,
                title: 'Allergies',
                onAdd: () => _showAllergyDialog(context, ref),
              ),
              const SizedBox(height: AppTokens.space8),
              if (allergies.isEmpty) ...[
                StatusChip(
                  icon: profile.allergyStatus == AllergyStatus.confirmedNone
                      ? Icons.check_circle_outline
                      : Icons.help_outline,
                  label: profile.allergyStatus == AllergyStatus.confirmedNone
                      ? 'No known allergies (user-confirmed)'
                      : 'Not recorded — confirm explicitly',
                ),
                if (profile.allergyStatus != AllergyStatus.confirmedNone) ...[
                  const SizedBox(height: AppTokens.space8),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final ok = await showConfirmDestructiveDialog(
                        context,
                        title: 'Confirm no known allergies?',
                        message:
                            'Only confirm this if you are sure ${profile.name} has no known allergies. '
                            'LifeVault never assumes an empty list means no allergies.',
                        confirmLabel: 'Yes, confirm',
                      );
                      if (!ok) return;
                      await ref
                          .read(repositoryProvider)
                          .confirmNoKnownAllergies(profile.id);
                      ref.read(dataRevisionProvider.notifier).bump();
                    },
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: const Text('Confirm "No known allergies"'),
                  ),
                ],
              ] else
                ...allergies.map(
                  (a) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(a.substance),
                    subtitle: Text(
                      [
                        a.severity.label,
                        if (a.reaction != null && a.reaction!.isNotEmpty)
                          'Reaction: ${a.reaction}',
                        if (!a.confirmed) 'Unconfirmed',
                      ].join(' • '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit allergy',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showAllergyDialog(context, ref, existing: a),
                        ),
                        IconButton(
                          tooltip: 'Delete allergy',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            await ref
                                .read(repositoryProvider)
                                .deleteAllergy(a.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 2. CONDITIONS
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.monitor_heart_outlined,
                title: 'Medical conditions',
                onAdd: () => _showConditionDialog(context, ref),
              ),
              const SizedBox(height: AppTokens.space8),
              if (conditions.isEmpty)
                const Text('No medical conditions recorded.')
              else
                ...conditions.map(
                  (c) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(c.name),
                    subtitle: Text(
                      [
                        c.status.label,
                        if (c.diagnosedDate != null)
                          '${c.isApproximateDate ? 'Approx. ' : ''}${c.diagnosedDate}',
                        'Updated ${AppFormatters.formatIsoDate(c.updatedAt)}',
                      ].join(' • '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit condition',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showConditionDialog(context, ref, existing: c),
                        ),
                        IconButton(
                          tooltip: 'Delete condition',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            await ref
                                .read(repositoryProvider)
                                .deleteCondition(c.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 3. MEDICATIONS
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.medication_outlined,
                title: 'Medications',
                onAdd: () => _showMedicationDialog(context, ref),
              ),
              const SizedBox(height: AppTokens.space8),
              if (meds.isEmpty)
                const Text('No medications recorded.')
              else
                ...meds.map(
                  (m) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      [
                        m.name,
                        if (m.strength != null && m.strength!.isNotEmpty)
                          m.strength!,
                      ].join(' '),
                    ),
                    subtitle: Text(
                      [
                        m.isActive ? 'Active' : 'Inactive',
                        if (m.dose != null && m.dose!.isNotEmpty) m.dose!,
                        if (m.frequency != null && m.frequency!.isNotEmpty)
                          m.frequency!,
                        if (m.purpose != null && m.purpose!.isNotEmpty)
                          m.purpose!,
                      ].join(' • '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit medication',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showMedicationDialog(context, ref, existing: m),
                        ),
                        IconButton(
                          tooltip: 'Delete medication',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            await ref
                                .read(repositoryProvider)
                                .deleteMedication(m.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 4. SURGERIES, ONGOING TREATMENT, IMPORTANT NOTES
        SectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.healing_outlined,
                title: 'Surgeries, treatment & notes',
                onAdd: () => _showEventDialog(context, ref),
              ),
              const SizedBox(height: AppTokens.space8),
              if (events.isEmpty)
                const Text(
                  'No surgeries, ongoing treatments, or notes recorded.',
                )
              else
                ...events.map(
                  (ev) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(ev.title),
                    subtitle: Text(
                      [
                        ev.eventType.label,
                        if (ev.eventDate != null && ev.eventDate!.isNotEmpty)
                          '${ev.isApproximateDate ? 'Approx. ' : ''}${ev.eventDate}',
                        if (ev.provider != null && ev.provider!.isNotEmpty)
                          ev.provider!,
                        if (ev.notes != null && ev.notes!.isNotEmpty) ev.notes!,
                      ].join(' • '),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Edit entry',
                          icon: const Icon(Icons.edit_outlined, size: 20),
                          onPressed: () =>
                              _showEventDialog(context, ref, existing: ev),
                        ),
                        IconButton(
                          tooltip: 'Delete entry',
                          icon: const Icon(Icons.delete_outline, size: 20),
                          onPressed: () async {
                            await ref
                                .read(repositoryProvider)
                                .deleteMedicalEvent(ev.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          },
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showAllergyDialog(
    BuildContext context,
    WidgetRef ref, {
    Allergy? existing,
  }) async {
    final substanceCtrl = TextEditingController(
      text: existing?.substance ?? '',
    );
    final reactionCtrl = TextEditingController(text: existing?.reaction ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var severity = existing?.severity ?? AllergySeverity.unknown;
    var confirmed = existing?.confirmed ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add allergy' : 'Edit allergy'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: substanceCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Substance *',
                    helperText: AppStrings.helpAllergy,
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: reactionCtrl,
                  decoration: const InputDecoration(labelText: 'Reaction'),
                ),
                const SizedBox(height: AppTokens.space12),
                DropdownButtonFormField<AllergySeverity>(
                  initialValue: severity,
                  decoration: const InputDecoration(labelText: 'Severity'),
                  items: AllergySeverity.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => severity = v);
                  },
                ),
                CheckboxListTile(
                  value: confirmed,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Confirmed'),
                  onChanged: (v) => setState(() => confirmed = v ?? false),
                ),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 2,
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
                if (substanceCtrl.text.trim().isEmpty) return;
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
          .saveAllergy(
            Allergy(
              id: existing?.id ?? _uuid.v4(),
              personId: profile.id,
              substance: substanceCtrl.text.trim(),
              reaction: reactionCtrl.text.trim().isEmpty
                  ? null
                  : reactionCtrl.text.trim(),
              severity: severity,
              confirmed: confirmed,
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  Future<void> _showConditionDialog(
    BuildContext context,
    WidgetRef ref, {
    MedicalCondition? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final dateCtrl = TextEditingController(text: existing?.diagnosedDate ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var status = existing?.status ?? ConditionStatus.current;
    var approx = existing?.isApproximateDate ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add condition' : 'Edit condition'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Condition name *',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                DropdownButtonFormField<ConditionStatus>(
                  initialValue: status,
                  decoration: const InputDecoration(labelText: 'Status'),
                  items: ConditionStatus.values
                      .map(
                        (s) => DropdownMenuItem(value: s, child: Text(s.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => status = v);
                  },
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Diagnosis date (e.g. 2021-05 or 2021)',
                  ),
                ),
                CheckboxListTile(
                  value: approx,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Approximate / unconfirmed date'),
                  onChanged: (v) => setState(() => approx = v ?? false),
                ),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 2,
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
      ),
    );

    if (saved == true) {
      final now = DateTime.now().toUtc().toIso8601String();
      await ref
          .read(repositoryProvider)
          .saveCondition(
            MedicalCondition(
              id: existing?.id ?? _uuid.v4(),
              personId: profile.id,
              name: nameCtrl.text.trim(),
              status: status,
              diagnosedDate: dateCtrl.text.trim().isEmpty
                  ? null
                  : dateCtrl.text.trim(),
              isApproximateDate: approx,
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  Future<void> _showMedicationDialog(
    BuildContext context,
    WidgetRef ref, {
    Medication? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final strengthCtrl = TextEditingController(text: existing?.strength ?? '');
    final doseCtrl = TextEditingController(text: existing?.dose ?? '');
    final freqCtrl = TextEditingController(text: existing?.frequency ?? '');
    final purposeCtrl = TextEditingController(text: existing?.purpose ?? '');
    final prescriberCtrl = TextEditingController(
      text: existing?.prescriber ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var isActive = existing?.isActive ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add medication' : 'Edit medication'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Medication name *',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: strengthCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Strength (e.g. 500 mg)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: doseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'User-entered dose (as prescribed)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: freqCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Frequency (e.g. Twice daily)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: purposeCtrl,
                  decoration: const InputDecoration(labelText: 'Purpose'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: prescriberCtrl,
                  decoration: const InputDecoration(labelText: 'Prescriber'),
                ),
                SwitchListTile(
                  value: isActive,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Currently active'),
                  onChanged: (v) => setState(() => isActive = v),
                ),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 2,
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
      ),
    );

    if (saved == true) {
      final now = DateTime.now().toUtc().toIso8601String();
      await ref
          .read(repositoryProvider)
          .saveMedication(
            Medication(
              id: existing?.id ?? _uuid.v4(),
              personId: profile.id,
              name: nameCtrl.text.trim(),
              strength: strengthCtrl.text.trim().isEmpty
                  ? null
                  : strengthCtrl.text.trim(),
              dose: doseCtrl.text.trim().isEmpty ? null : doseCtrl.text.trim(),
              frequency: freqCtrl.text.trim().isEmpty
                  ? null
                  : freqCtrl.text.trim(),
              purpose: purposeCtrl.text.trim().isEmpty
                  ? null
                  : purposeCtrl.text.trim(),
              prescriber: prescriberCtrl.text.trim().isEmpty
                  ? null
                  : prescriberCtrl.text.trim(),
              isActive: isActive,
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  Future<void> _showEventDialog(
    BuildContext context,
    WidgetRef ref, {
    MedicalEvent? existing,
  }) async {
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final dateCtrl = TextEditingController(text: existing?.eventDate ?? '');
    final providerCtrl = TextEditingController(text: existing?.provider ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var type = existing?.eventType ?? MedicalEventType.surgery;
    var approx = existing?.isApproximateDate ?? false;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add record' : 'Edit record'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<MedicalEventType>(
                  initialValue: type,
                  decoration: const InputDecoration(labelText: 'Type'),
                  items: MedicalEventType.values
                      .map(
                        (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                      )
                      .toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => type = v);
                  },
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: titleCtrl,
                  decoration: const InputDecoration(labelText: 'Title *'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: dateCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Date (optional)',
                  ),
                ),
                CheckboxListTile(
                  value: approx,
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Approximate date'),
                  onChanged: (v) => setState(() => approx = v ?? false),
                ),
                TextField(
                  controller: providerCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Hospital / Doctor (optional)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: notesCtrl,
                  decoration: const InputDecoration(labelText: 'Notes'),
                  maxLines: 3,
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
                if (titleCtrl.text.trim().isEmpty) return;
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
          .saveMedicalEvent(
            MedicalEvent(
              id: existing?.id ?? _uuid.v4(),
              personId: profile.id,
              eventType: type,
              title: titleCtrl.text.trim(),
              eventDate: dateCtrl.text.trim().isEmpty
                  ? null
                  : dateCtrl.text.trim(),
              isApproximateDate: approx,
              provider: providerCtrl.text.trim().isEmpty
                  ? null
                  : providerCtrl.text.trim(),
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.onAdd,
  });

  final IconData icon;
  final String title;
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: AppTokens.space8),
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleMedium),
        ),
        TextButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add, size: 18),
          label: const Text('Add'),
        ),
      ],
    );
  }
}
