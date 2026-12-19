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

/// Emergency Contacts directory: uniform layout, single CTA when empty.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});
  static const _uuid = Uuid();

  Future<void> _showContactDialog(
    BuildContext context,
    WidgetRef ref, {
    EmergencyContact? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final relCtrl = TextEditingController(
      text: existing?.relationshipType ?? '',
    );
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final altCtrl = TextEditingController(text: existing?.alternatePhone ?? '');
    final addrCtrl = TextEditingController(text: existing?.address ?? '');
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');
    var priority = existing?.priority ?? 1;

    final profiles = ref.read(profilesProvider).value ?? [];
    final existingLinks = existing != null
        ? await ref
              .read(repositoryProvider)
              .getLinkedPersonIdsForContact(existing.id)
        : profiles.map((p) => p.id).toList();
    final selectedPersonIds = existingLinks.toSet();

    if (!context.mounted) return;
    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add contact' : 'Edit contact'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name *'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: relCtrl,
                  decoration: const InputDecoration(labelText: 'Relationship'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Primary phone *',
                    helperText: AppStrings.helpEmergencyContact,
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: altCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(
                    labelText: 'Alternate phone',
                  ),
                ),
                const SizedBox(height: AppTokens.space12),
                DropdownButtonFormField<int>(
                  initialValue: priority,
                  decoration: const InputDecoration(labelText: 'Priority'),
                  items: const [
                    DropdownMenuItem(value: 1, child: Text('1 — Primary')),
                    DropdownMenuItem(value: 2, child: Text('2 — Secondary')),
                    DropdownMenuItem(value: 3, child: Text('3 — Backup')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => priority = v);
                  },
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: addrCtrl,
                  decoration: const InputDecoration(labelText: 'Address'),
                ),
                const SizedBox(height: AppTokens.space12),
                TextField(
                  controller: notesCtrl,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: 'Notes'),
                ),
                if (profiles.isNotEmpty) ...[
                  const SizedBox(height: AppTokens.space12),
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
                if (nameCtrl.text.trim().isEmpty ||
                    !AppFormatters.isValidPhone(phoneCtrl.text)) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                      content: Text('Enter a name and valid phone number.'),
                    ),
                  );
                  return;
                }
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
          .saveContact(
            EmergencyContact(
              id: existing?.id ?? _uuid.v4(),
              name: nameCtrl.text.trim(),
              relationshipType: relCtrl.text.trim().isEmpty
                  ? null
                  : relCtrl.text.trim(),
              phone: phoneCtrl.text.trim(),
              alternatePhone: altCtrl.text.trim().isEmpty
                  ? null
                  : altCtrl.text.trim(),
              address: addrCtrl.text.trim().isEmpty
                  ? null
                  : addrCtrl.text.trim(),
              notes: notesCtrl.text.trim().isEmpty
                  ? null
                  : notesCtrl.text.trim(),
              priority: priority,
              createdAt: existing?.createdAt ?? now,
              updatedAt: now,
            ),
            linkedPersonIds: selectedPersonIds.toList(),
            isPrimary: priority == 1,
          );
      ref.read(dataRevisionProvider.notifier).bump();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(contactsProvider);
    final hasItems = contactsAsync.value?.isNotEmpty == true;

    return Scaffold(
      appBar: const AppTopBar(
        title: 'Contacts',
        actions: [
          HelpIconButton(title: 'Contacts', help: AppStrings.helpContacts),
        ],
      ),
      floatingActionButton: hasItems
          ? FloatingActionButton(
              tooltip: 'Add contact',
              onPressed: () => _showContactDialog(context, ref),
              child: const Icon(Icons.add),
            )
          : null,
      body: contactsAsync.when(
        loading: () => const LoadingStateView(),
        error: (_, _) =>
            const ErrorStateView(message: 'Could not load contacts.'),
        data: (contacts) {
          if (contacts.isEmpty) {
            return EmptyState(
              icon: Icons.contact_phone_outlined,
              title: 'No emergency contacts yet',
              message:
                  '${AppStrings.helpContacts.what}\n${AppStrings.helpContacts.add}',
              actionLabel: 'Add contact',
              onAction: () => _showContactDialog(context, ref),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space16,
              AppTokens.screenPadding,
              96,
            ),
            itemCount: contacts.length,
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.cardGap),
            itemBuilder: (ctx, i) {
              final c = contacts[i];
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
                                c.name,
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              Text(
                                [
                                  'Priority ${c.priority}',
                                  if (c.relationshipType != null)
                                    c.relationshipType!,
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
                              _showContactDialog(context, ref, existing: c),
                        ),
                        IconButton(
                          tooltip: 'Delete',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () async {
                            final ok = await showConfirmDestructiveDialog(
                              context,
                              title: 'Delete ${c.name}?',
                              message: 'Remove this emergency contact?',
                            );
                            if (ok) {
                              await ref
                                  .read(repositoryProvider)
                                  .deleteContact(c.id);
                              ref.read(dataRevisionProvider.notifier).bump();
                            }
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: AppTokens.space4),
                    SelectableText(
                      c.phone,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: AppTokens.space12),
                    Row(
                      children: [
                        Expanded(
                          child: PrimaryButton(
                            label: 'Call',
                            icon: Icons.call_outlined,
                            height: AppTokens.minTouchTarget,
                            onPressed: () async {
                              final res = await OsHandoff.dialPhone(c.phone);
                              if (context.mounted) {
                                OsHandoff.showResultSnackBar(context, res);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Expanded(
                          child: SecondaryButton(
                            label: 'SMS',
                            icon: Icons.sms_outlined,
                            height: AppTokens.minTouchTarget,
                            onPressed: () async {
                              final res = await OsHandoff.sendSms(c.phone);
                              if (context.mounted) {
                                OsHandoff.showResultSnackBar(context, res);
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
    );
  }
}
