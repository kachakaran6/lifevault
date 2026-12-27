import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Complete medical summary section embedded inside a profile detail screen.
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
    final theme = Theme.of(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. ALLERGIES
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.warning_amber_outlined,
                title: 'Allergies',
                count: allergies.length,
                accentColor: allergies.isNotEmpty
                    ? AppTokens.emergencyRed
                    : null,
                onAdd: () => _showAllergySheet(context, ref),
              ),
              const SizedBox(height: AppTokens.space12),
              if (allergies.isEmpty) ...[
                StatusChip(
                  icon: profile.allergyStatus == AllergyStatus.confirmedNone
                      ? Icons.check_circle_outline
                      : Icons.help_outline,
                  label: profile.allergyStatus == AllergyStatus.confirmedNone
                      ? 'No known allergies (user-confirmed)'
                      : 'Not recorded — confirm explicitly',
                  backgroundColor:
                      profile.allergyStatus == AllergyStatus.confirmedNone
                      ? (theme.brightness == Brightness.dark
                            ? AppTokens.careGreenDark
                            : AppTokens.careGreenLight)
                      : null,
                  foregroundColor:
                      profile.allergyStatus == AllergyStatus.confirmedNone
                      ? AppTokens.careGreen
                      : null,
                ),
                if (profile.allergyStatus != AllergyStatus.confirmedNone) ...[
                  const SizedBox(height: AppTokens.space12),
                  SecondaryButton(
                    label: 'Confirm "No known allergies"',
                    icon: Icons.check_circle_outline,
                    height: AppTokens.minTouchTarget,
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
                  ),
                ],
              ] else
                ...allergies.asMap().entries.map((entry) {
                  final a = entry.value;
                  final isLast = entry.key == allergies.length - 1;
                  return Column(
                    children: [
                      _RecordRow(
                        title: a.substance,
                        badges: [
                          _MetaPill(
                            label: a.severity.label,
                            isAlert:
                                a.severity == AllergySeverity.severe ||
                                a.severity == AllergySeverity.moderate,
                          ),
                          if (!a.confirmed)
                            const _MetaPill(label: 'Unconfirmed'),
                        ],
                        detail: (a.reaction != null && a.reaction!.isNotEmpty)
                            ? 'Reaction: ${a.reaction}'
                            : a.notes,
                        onEdit: () =>
                            _showAllergySheet(context, ref, existing: a),
                        onDelete: () async {
                          final ok = await showConfirmDestructiveDialog(
                            context,
                            title: 'Delete ${a.substance}?',
                            message: 'Remove this allergy record?',
                          );
                          if (ok) {
                            await ref
                                .read(repositoryProvider)
                                .deleteAllergy(a.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          }
                        },
                      ),
                      if (!isLast) const Divider(),
                    ],
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 2. CONDITIONS
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.monitor_heart_outlined,
                title: 'Medical conditions',
                count: conditions.length,
                onAdd: () => _showConditionSheet(context, ref),
              ),
              const SizedBox(height: AppTokens.space12),
              if (conditions.isEmpty)
                Text(
                  'No medical conditions recorded.',
                  style: theme.textTheme.bodyMedium,
                )
              else
                ...conditions.asMap().entries.map((entry) {
                  final c = entry.value;
                  final isLast = entry.key == conditions.length - 1;
                  return Column(
                    children: [
                      _RecordRow(
                        title: c.name,
                        badges: [_MetaPill(label: c.status.label)],
                        detail: [
                          if (c.diagnosedDate != null)
                            '${c.isApproximateDate ? 'Approx. ' : ''}${c.diagnosedDate}',
                          'Updated ${AppFormatters.formatIsoDate(c.updatedAt)}',
                        ].join(' · '),
                        onEdit: () =>
                            _showConditionSheet(context, ref, existing: c),
                        onDelete: () async {
                          final ok = await showConfirmDestructiveDialog(
                            context,
                            title: 'Delete ${c.name}?',
                            message: 'Remove this condition record?',
                          );
                          if (ok) {
                            await ref
                                .read(repositoryProvider)
                                .deleteCondition(c.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          }
                        },
                      ),
                      if (!isLast) const Divider(),
                    ],
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 3. MEDICATIONS
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.medication_outlined,
                title: 'Medications',
                count: meds.length,
                onAdd: () => _showMedicationSheet(context, ref),
              ),
              const SizedBox(height: AppTokens.space12),
              if (meds.isEmpty)
                Text(
                  'No medications recorded.',
                  style: theme.textTheme.bodyMedium,
                )
              else
                ...meds.asMap().entries.map((entry) {
                  final m = entry.value;
                  final isLast = entry.key == meds.length - 1;
                  return Column(
                    children: [
                      _RecordRow(
                        title: [
                          m.name,
                          if (m.strength != null && m.strength!.isNotEmpty)
                            m.strength!,
                        ].join(' '),
                        badges: [
                          _MetaPill(
                            label: m.isActive ? 'Active' : 'Inactive',
                            isPositive: m.isActive,
                          ),
                        ],
                        detail: [
                          if (m.dose != null && m.dose!.isNotEmpty) m.dose!,
                          if (m.frequency != null && m.frequency!.isNotEmpty)
                            m.frequency!,
                          if (m.purpose != null && m.purpose!.isNotEmpty)
                            m.purpose!,
                        ].join(' · '),
                        onEdit: () =>
                            _showMedicationSheet(context, ref, existing: m),
                        onDelete: () async {
                          final ok = await showConfirmDestructiveDialog(
                            context,
                            title: 'Delete ${m.name}?',
                            message: 'Remove this medication record?',
                          );
                          if (ok) {
                            await ref
                                .read(repositoryProvider)
                                .deleteMedication(m.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          }
                        },
                      ),
                      if (!isLast) const Divider(),
                    ],
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),

        // 4. SURGERIES, ONGOING TREATMENT, IMPORTANT NOTES
        InfoCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _SectionHeader(
                icon: Icons.healing_outlined,
                title: 'Surgeries, treatment & notes',
                count: events.length,
                onAdd: () => _showEventSheet(context, ref),
              ),
              const SizedBox(height: AppTokens.space12),
              if (events.isEmpty)
                Text(
                  'No surgeries, ongoing treatments, or notes recorded.',
                  style: theme.textTheme.bodyMedium,
                )
              else
                ...events.asMap().entries.map((entry) {
                  final ev = entry.value;
                  final isLast = entry.key == events.length - 1;
                  return Column(
                    children: [
                      _RecordRow(
                        title: ev.title,
                        badges: [_MetaPill(label: ev.eventType.label)],
                        detail: [
                          if (ev.eventDate != null && ev.eventDate!.isNotEmpty)
                            '${ev.isApproximateDate ? 'Approx. ' : ''}${ev.eventDate}',
                          if (ev.provider != null && ev.provider!.isNotEmpty)
                            ev.provider!,
                          if (ev.notes != null && ev.notes!.isNotEmpty)
                            ev.notes!,
                        ].join(' · '),
                        onEdit: () =>
                            _showEventSheet(context, ref, existing: ev),
                        onDelete: () async {
                          final ok = await showConfirmDestructiveDialog(
                            context,
                            title: 'Delete ${ev.title}?',
                            message: 'Remove this record?',
                          );
                          if (ok) {
                            await ref
                                .read(repositoryProvider)
                                .deleteMedicalEvent(ev.id, profile.id);
                            ref.read(dataRevisionProvider.notifier).bump();
                          }
                        },
                      ),
                      if (!isLast) const Divider(),
                    ],
                  );
                }),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showAllergySheet(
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
    String? error;

    final saved = await showAppFormSheet<bool>(
      context,
      title: existing == null ? 'Add allergy' : 'Edit allergy',
      subtitle: profile.name,
      primaryLabel: existing == null ? 'Save allergy' : 'Update allergy',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: substanceCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Substance *',
              helperText: AppStrings.helpAllergy,
              errorText: error,
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: reactionCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              labelText: 'Reaction (e.g. Rash, swelling)',
            ),
          ),
          const SizedBox(height: AppTokens.space16),
          Text('Severity', style: Theme.of(ctx).textTheme.labelSmall),
          const SizedBox(height: AppTokens.space8),
          Wrap(
            spacing: AppTokens.space8,
            runSpacing: AppTokens.space8,
            children: AllergySeverity.values
                .map(
                  (s) => ChoiceChip(
                    label: Text(s.label),
                    selected: severity == s,
                    onSelected: (_) => setState(() => severity = s),
                  ),
                )
                .toList(),
          ),
          const SizedBox(height: AppTokens.space8),
          CheckboxListTile(
            value: confirmed,
            contentPadding: EdgeInsets.zero,
            title: const Text('Confirmed by doctor or test'),
            onChanged: (v) => setState(() => confirmed = v ?? false),
          ),
          TextField(
            controller: notesCtrl,
            decoration: const InputDecoration(labelText: 'Notes'),
            maxLines: 2,
          ),
        ],
      ),
      onSubmit: (ctx, setState) => () {
        if (substanceCtrl.text.trim().isEmpty) {
          setState(() => error = 'Please enter the substance.');
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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

  Future<void> _showConditionSheet(
    BuildContext context,
    WidgetRef ref, {
    MedicalCondition? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final dateCtrl = TextEditingController(text: existing?.diagnosedDate ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var status = existing?.status ?? ConditionStatus.current;
    var approx = existing?.isApproximateDate ?? false;
    String? error;

    final saved = await showAppFormSheet<bool>(
      context,
      title: existing == null ? 'Add condition' : 'Edit condition',
      subtitle: profile.name,
      primaryLabel: existing == null ? 'Save condition' : 'Update condition',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: 'Condition name *',
              errorText: error,
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          DropdownButtonFormField<ConditionStatus>(
            initialValue: status,
            decoration: const InputDecoration(labelText: 'Status'),
            items: ConditionStatus.values
                .map((s) => DropdownMenuItem(value: s, child: Text(s.label)))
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
      onSubmit: (ctx, setState) => () {
        if (nameCtrl.text.trim().isEmpty) {
          setState(() => error = 'Please enter the condition name.');
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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

  Future<void> _showMedicationSheet(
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
    String? error;

    final saved = await showAppFormSheet<bool>(
      context,
      title: existing == null ? 'Add medication' : 'Edit medication',
      subtitle: profile.name,
      primaryLabel: existing == null ? 'Save medication' : 'Update medication',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Medication name *',
              errorText: error,
            ),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: strengthCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Strength',
                    hintText: '500 mg',
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: TextField(
                  controller: doseCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Dose',
                    hintText: '1 tablet',
                  ),
                ),
              ),
            ],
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
      onSubmit: (ctx, setState) => () {
        if (nameCtrl.text.trim().isEmpty) {
          setState(() => error = 'Please enter the medication name.');
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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

  Future<void> _showEventSheet(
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
    String? error;

    final saved = await showAppFormSheet<bool>(
      context,
      title: existing == null ? 'Add record' : 'Edit record',
      subtitle: profile.name,
      primaryLabel: existing == null ? 'Save record' : 'Update record',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<MedicalEventType>(
            initialValue: type,
            decoration: const InputDecoration(labelText: 'Type'),
            items: MedicalEventType.values
                .map((t) => DropdownMenuItem(value: t, child: Text(t.label)))
                .toList(),
            onChanged: (v) {
              if (v != null) setState(() => type = v);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: titleCtrl,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(labelText: 'Title *', errorText: error),
            onChanged: (_) {
              if (error != null) setState(() => error = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: dateCtrl,
            decoration: const InputDecoration(labelText: 'Date (optional)'),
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
      onSubmit: (ctx, setState) => () {
        if (titleCtrl.text.trim().isEmpty) {
          setState(() => error = 'Please enter a title.');
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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
    required this.count,
    required this.onAdd,
    this.accentColor,
  });

  final IconData icon;
  final String title;
  final int count;
  final VoidCallback onAdd;
  final Color? accentColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = accentColor ?? theme.colorScheme.primary;
    return Row(
      children: [
        IconBadge(
          icon: icon,
          size: 36,
          iconSize: 18,
          color: c,
          backgroundColor: c.withValues(alpha: 0.12),
        ),
        const SizedBox(width: AppTokens.space12),
        Expanded(
          child: Row(
            children: [
              Flexible(
                child: Text(
                  title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (count > 0) ...[
                const SizedBox(width: AppTokens.space8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.surfaceContainer,
                    borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                  ),
                  child: Text(
                    '$count',
                    style: theme.textTheme.labelSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ],
          ),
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

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.title,
    required this.badges,
    required this.onEdit,
    required this.onDelete,
    this.detail,
  });

  final String title;
  final List<Widget> badges;
  final String? detail;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (badges.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Wrap(spacing: 6, runSpacing: 6, children: badges),
                ],
                if (detail != null && detail!.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(detail!, style: theme.textTheme.labelSmall),
                ],
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit',
            icon: const Icon(Icons.edit_outlined, size: 20),
            onPressed: onEdit,
          ),
          IconButton(
            tooltip: 'Delete',
            icon: const Icon(Icons.delete_outline, size: 20),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({
    required this.label,
    this.isAlert = false,
    this.isPositive = false,
  });

  final String label;
  final bool isAlert;
  final bool isPositive;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final bg = isAlert
        ? (isDark
              ? AppTokens.emergencyRedContainerDark
              : AppTokens.emergencyRedContainerLight)
        : (isPositive
              ? (isDark ? AppTokens.careGreenDark : AppTokens.careGreenLight)
              : theme.colorScheme.surfaceContainer);
    final fg = isAlert
        ? (isDark ? const Color(0xFFFECACA) : AppTokens.emergencyRed)
        : (isPositive
              ? (isDark ? const Color(0xFF86EFAC) : AppTokens.careGreen)
              : theme.colorScheme.onSurfaceVariant);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      ),
      child: Text(
        label,
        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: fg),
      ),
    );
  }
}
