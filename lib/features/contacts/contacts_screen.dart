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

/// Emergency Contacts directory: priority pills, icon badges, form sheet.
class ContactsScreen extends ConsumerWidget {
  const ContactsScreen({super.key});
  static const _uuid = Uuid();

  Future<void> _showContactSheet(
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
    String? nameError;
    String? phoneError;

    final profiles = ref.read(profilesProvider).value ?? [];
    final existingLinks = existing != null
        ? await ref
              .read(repositoryProvider)
              .getLinkedPersonIdsForContact(existing.id)
        : profiles.map((p) => p.id).toList();
    final selectedPersonIds = existingLinks.toSet();

    if (!context.mounted) return;
    final saved = await showAppFormSheet<bool>(
      context,
      title: existing == null ? 'Add contact' : 'Edit contact',
      subtitle: 'Quick-dial in Emergency Mode',
      primaryLabel: existing == null ? 'Save contact' : 'Update contact',
      builder: (ctx, setState) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            controller: nameCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              labelText: 'Name *',
              errorText: nameError,
            ),
            onChanged: (_) {
              if (nameError != null) setState(() => nameError = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: relCtrl,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Relationship'),
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: phoneCtrl,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText: 'Primary phone *',
              helperText: AppStrings.helpEmergencyContact,
              errorText: phoneError,
            ),
            onChanged: (_) {
              if (phoneError != null) setState(() => phoneError = null);
            },
          ),
          const SizedBox(height: AppTokens.space12),
          TextField(
            controller: altCtrl,
            keyboardType: TextInputType.phone,
            decoration: const InputDecoration(labelText: 'Alternate phone'),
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
            const SizedBox(height: AppTokens.space16),
            Text('Link to profiles', style: Theme.of(ctx).textTheme.labelSmall),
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
      onSubmit: (ctx, setState) => () {
        var valid = true;
        if (nameCtrl.text.trim().isEmpty) {
          nameError = 'Please enter a contact name.';
          valid = false;
        }
        if (!AppFormatters.isValidPhone(phoneCtrl.text)) {
          phoneError = 'Enter a valid phone number (7–15 digits).';
          valid = false;
        }
        if (!valid) {
          setState(() {});
          return;
        }
        Navigator.of(ctx).pop(true);
      },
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

  String _priorityLabel(int p) => switch (p) {
    1 => 'Primary',
    2 => 'Secondary',
    _ => 'Backup',
  };

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contactsAsync = ref.watch(contactsProvider);
    final hasItems = contactsAsync.value?.isNotEmpty == true;
    final theme = Theme.of(context);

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
              onPressed: () => _showContactSheet(context, ref),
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
              onAction: () => _showContactSheet(context, ref),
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
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IconBadge(icon: Icons.contact_phone_outlined),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.name, style: theme.textTheme.titleMedium),
                              const SizedBox(height: 2),
                              Text(
                                [
                                  _priorityLabel(c.priority),
                                  if (c.relationshipType != null)
                                    c.relationshipType!,
                                ].join(' · '),
                                style: theme.textTheme.labelSmall,
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _showContactSheet(context, ref, existing: c),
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
                    const SizedBox(height: AppTokens.space12),
                    SelectableText(
                      c.phone,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                        fontFeatures: const [FontFeature.tabularFigures()],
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
