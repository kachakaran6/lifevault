import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Insurance policies CRUD with masked policy numbers and helpline handoffs (PRD §Insurance).
class InsuranceScreen extends ConsumerWidget {
  const InsuranceScreen({super.key, this.initialPersonId});

  final String? initialPersonId;
  static const _uuid = Uuid();

  Future<void> _showPolicyDialog(
    BuildContext context,
    WidgetRef ref, {
    InsurancePolicy? existing,
  }) async {
    final profiles = ref.read(profilesProvider).value ?? [];
    if (profiles.isEmpty && existing == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create a person profile first.')),
      );
      return;
    }

    var personId = existing?.personId ?? initialPersonId ?? profiles.first.id;
    final providerCtrl = TextEditingController(text: existing?.provider ?? '');
    final holderCtrl = TextEditingController(
      text: existing?.policyholder ?? '',
    );
    final numberCtrl = TextEditingController(
      text: existing?.policyNumber ?? '',
    );
    final covCtrl = TextEditingController(text: existing?.coverageAmount ?? '');
    final expCtrl = TextEditingController(text: existing?.expiryDate ?? '');
    final tpaCtrl = TextEditingController(text: existing?.tpa ?? '');
    final helpCtrl = TextEditingController(text: existing?.helplinePhone ?? '');
    final cashlessCtrl = TextEditingController(
      text: existing?.cashlessHelpline ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(
            existing == null ? 'Add insurance policy' : 'Edit policy',
          ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (existing == null)
                  DropdownButtonFormField<String>(
                    initialValue: personId,
                    decoration: const InputDecoration(labelText: 'Person'),
                    items: profiles
                        .map(
                          (p) => DropdownMenuItem(
                            value: p.id,
                            child: Text(p.name),
                          ),
                        )
                        .toList(),
                    onChanged: (v) {
                      if (v != null) setState(() => personId = v);
                    },
                  ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: providerCtrl,
                  decoration: const InputDecoration(labelText: 'Provider *'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: holderCtrl,
                  decoration: const InputDecoration(labelText: 'Policyholder'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: numberCtrl,
                  decoration: const InputDecoration(labelText: 'Policy number'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: covCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Coverage amount',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: expCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Expiry date (YYYY-MM-DD)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: tpaCtrl,
                  decoration: const InputDecoration(
                    labelText: 'TPA (optional)',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: helpCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Claim helpline',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: cashlessCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Cashless helpline',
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
                if (providerCtrl.text.trim().isEmpty) return;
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
          .saveInsurancePolicy(
            InsurancePolicy(
              id: existing?.id ?? _uuid.v4(),
              personId: personId,
              provider: providerCtrl.text.trim(),
              policyholder: holderCtrl.text.trim().isEmpty
                  ? null
                  : holderCtrl.text.trim(),
              policyNumber: numberCtrl.text.trim().isEmpty
                  ? null
                  : numberCtrl.text.trim(),
              coverageAmount: covCtrl.text.trim().isEmpty
                  ? null
                  : covCtrl.text.trim(),
              expiryDate: expCtrl.text.trim().isEmpty
                  ? null
                  : expCtrl.text.trim(),
              tpa: tpaCtrl.text.trim().isEmpty ? null : tpaCtrl.text.trim(),
              helplinePhone: helpCtrl.text.trim().isEmpty
                  ? null
                  : helpCtrl.text.trim(),
              cashlessHelpline: cashlessCtrl.text.trim().isEmpty
                  ? null
                  : cashlessCtrl.text.trim(),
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
    final policiesAsync = initialPersonId != null
        ? ref.watch(profileInsuranceProvider(initialPersonId!))
        : ref.watch(insuranceProvider);
    final profiles = ref.watch(profilesProvider).value ?? [];
    final profileMap = {for (final p in profiles) p.id: p.name};

    return Scaffold(
      appBar: AppBar(title: const Text('Insurance')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showPolicyDialog(context, ref),
        icon: const Icon(Icons.add),
        label: const Text('Add policy'),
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
                  'Policy numbers are masked by default. Stored details do not '
                  'guarantee network status or claim acceptance.',
            ),
          ),
          Expanded(
            child: policiesAsync.when(
              loading: () => const LoadingStateView(),
              error: (_, _) => const ErrorStateView(
                message: 'Could not load insurance policies.',
              ),
              data: (policies) {
                if (policies.isEmpty) {
                  return EmptyStateView(
                    icon: Icons.health_and_safety_outlined,
                    title: 'No insurance policies yet',
                    message:
                        'Add health insurance policies, helplines, and expiry dates for quick access.',
                    actionLabel: 'Add policy',
                    onAction: () => _showPolicyDialog(context, ref),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(
                    AppTokens.gutter,
                    AppTokens.space16,
                    AppTokens.gutter,
                    96,
                  ),
                  itemCount: policies.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppTokens.space12),
                  itemBuilder: (ctx, i) {
                    final pol = policies[i];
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
                                      pol.provider,
                                      style: Theme.of(
                                        context,
                                      ).textTheme.titleMedium,
                                    ),
                                    Text(
                                      profileMap[pol.personId] ??
                                          'Saved profile',
                                      style: Theme.of(
                                        context,
                                      ).textTheme.bodyMedium,
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                tooltip: 'Edit policy',
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _showPolicyDialog(
                                  context,
                                  ref,
                                  existing: pol,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Delete policy',
                                icon: const Icon(Icons.delete_outline),
                                onPressed: () async {
                                  final ok = await showConfirmDestructiveDialog(
                                    context,
                                    title: 'Delete ${pol.provider}?',
                                    message: 'Remove this insurance policy?',
                                  );
                                  if (ok) {
                                    await ref
                                        .read(repositoryProvider)
                                        .deleteInsurancePolicy(
                                          pol.id,
                                          pol.personId,
                                        );
                                    ref
                                        .read(dataRevisionProvider.notifier)
                                        .bump();
                                  }
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: AppTokens.space8),
                          MaskedTextRow(
                            label: 'Policy number',
                            value: pol.policyNumber,
                          ),
                          const SizedBox(height: AppTokens.space4),
                          Text(
                            [
                              if (pol.coverageAmount != null)
                                'Cover: ${pol.coverageAmount}',
                              if (pol.expiryDate != null)
                                'Expires: ${pol.expiryDate}',
                              'Updated: ${AppFormatters.formatIsoDate(pol.lastVerifiedAt)}',
                            ].join(' • '),
                            style: Theme.of(context).textTheme.bodyMedium,
                          ),
                          const SizedBox(height: AppTokens.space12),
                          Wrap(
                            spacing: AppTokens.space8,
                            children: [
                              if (pol.cashlessHelpline != null)
                                FilledButton.tonalIcon(
                                  onPressed: () async {
                                    final res = await OsHandoff.dialPhone(
                                      pol.cashlessHelpline!,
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
                                  label: const Text('Cashless helpline'),
                                ),
                              if (pol.helplinePhone != null)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final res = await OsHandoff.dialPhone(
                                      pol.helplinePhone!,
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
                                  label: const Text('Helpline'),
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
