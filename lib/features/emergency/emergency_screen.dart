import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// High-contrast, fast Emergency Mode screen following exact PRD 1→10 order.
/// Uses fixed semantic colors (independent of accent palette) and zero decorative motion.
class EmergencyScreen extends ConsumerWidget {
  const EmergencyScreen({super.key, this.personId});

  final String? personId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);

    return profilesAsync.when(
      loading: () => const Scaffold(
        body: LoadingStateView(message: 'Loading emergency summary...'),
      ),
      error: (_, _) => Scaffold(
        appBar: AppBar(title: const Text('Emergency Mode')),
        body: const ErrorStateView(message: 'Could not load profiles.'),
      ),
      data: (profiles) {
        if (profiles.isEmpty) {
          return Scaffold(
            appBar: AppBar(title: const Text('Emergency Mode')),
            body: EmptyStateView(
              icon: Icons.emergency_outlined,
              title: 'No profiles yet',
              message: 'Create a profile first to use Emergency Mode.',
              actionLabel: 'Create profile',
              onAction: () => context.go('/profiles/new'),
            ),
          );
        }

        final selectedId = personId ?? profiles.first.id;
        final summaryAsync = ref.watch(emergencySummaryProvider(selectedId));

        return Scaffold(
          backgroundColor: Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF09090B)
              : Colors.white,
          appBar: AppBar(
            backgroundColor: AppTokens.emergencyRed,
            foregroundColor: Colors.white,
            title: const Text(
              'EMERGENCY MODE',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.6,
              ),
            ),
            actions: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => context.go('/home'),
                icon: const Icon(Icons.close, color: Colors.white),
                label: const Text('Exit'),
              ),
            ],
          ),
          body: Column(
            children: [
              // Multi-profile quick switcher when more than one profile exists
              if (profiles.length > 1)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.gutter,
                    vertical: AppTokens.space8,
                  ),
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF18181B)
                      : const Color(0xFFFEE2E2),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: profiles.map((p) {
                        final isSelected = p.id == selectedId;
                        return Padding(
                          padding: const EdgeInsets.only(
                            right: AppTokens.space8,
                          ),
                          child: ChoiceChip(
                            selected: isSelected,
                            label: Text(p.name),
                            onSelected: (_) => context.go('/emergency/${p.id}'),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              Expanded(
                child: summaryAsync.when(
                  loading: () =>
                      const LoadingStateView(message: 'Preparing summary...'),
                  error: (_, _) => const ErrorStateView(
                    message: 'Could not load emergency summary.',
                  ),
                  data: (summary) => _EmergencySummaryBody(summary: summary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmergencySummaryBody extends StatelessWidget {
  const _EmergencySummaryBody({required this.summary});
  final EmergencySummary summary;

  @override
  Widget build(BuildContext context) {
    final p = summary.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dob = p.dob != null ? DateTime.tryParse(p.dob!) : null;
    final age = AppFormatters.calculateAgeYears(dob) ?? p.approximateAge;
    final fg = isDark ? Colors.white : const Color(0xFF0F172A);
    final muted = isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155);
    final cardBg = isDark ? const Color(0xFF18181B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF3F3F46) : const Color(0xFFCBD5E1);

    return ListView(
      padding: const EdgeInsets.all(AppTokens.gutter),
      children: [
        // 1. Name, age/DOB, profile last-updated date
        _EmgCard(
          bg: cardBg,
          border: AppTokens.emergencyRed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name,
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: fg,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                [
                  if (dob != null)
                    'DOB: ${AppFormatters.formatDate(dob)}${age != null ? ' ($age yrs)' : ''}'
                  else if (age != null)
                    'Approx. age: $age yrs (unconfirmed)'
                  else
                    'Age / DOB: Not provided',
                  if (p.gender != null) p.gender!,
                ].join(' • '),
                style: TextStyle(fontSize: 16, color: muted),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                'Last updated: ${AppFormatters.formatIsoDate(p.updatedAt)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 2. Blood group (marked user-entered or unknown)
        _EmgCard(
          bg: isDark ? const Color(0xFF450A0A) : const Color(0xFFFEE2E2),
          border: AppTokens.emergencyRed,
          child: Row(
            children: [
              const Icon(
                Icons.bloodtype,
                size: 32,
                color: AppTokens.emergencyRed,
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BLOOD GROUP',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: muted,
                      ),
                    ),
                    Text(
                      p.isBloodGroupKnown
                          ? p.bloodGroup
                          : 'Unknown / Not tested',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    if (p.isBloodGroupKnown)
                      Text(
                        p.bloodGroupConfirmed
                            ? 'Marked confirmed by user'
                            : 'User-entered (unconfirmed)',
                        style: TextStyle(fontSize: 13, color: muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 3. Critical allergies / reactions
        _EmgSection(
          title: '3. Allergies & reactions',
          icon: Icons.warning_amber,
          bg: cardBg,
          border: summary.allergies.isNotEmpty
              ? AppTokens.emergencyRed
              : border,
          child: summary.allergies.isEmpty
              ? Text(
                  p.allergyStatus == AllergyStatus.confirmedNone
                      ? 'No known allergies (explicitly confirmed by user).'
                      : 'Unknown / Not recorded — do not assume no allergies.',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: fg,
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.allergies
                      .map(
                        (a) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Text(
                            '• ${a.substance} [${a.severity.label}]'
                            '${a.reaction != null ? ' — ${a.reaction}' : ''}'
                            '${!a.confirmed ? ' (unconfirmed)' : ''}',
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 4. Important medical conditions
        _EmgSection(
          title: '4. Medical conditions',
          icon: Icons.monitor_heart_outlined,
          bg: cardBg,
          border: border,
          child: summary.conditions.isEmpty
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.conditions
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '• ${c.name} (${c.status.label})'
                            '${c.notes != null ? ' — ${c.notes}' : ''}',
                            style: TextStyle(fontSize: 16, color: fg),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 5. Current medications and user-entered instructions
        _EmgSection(
          title: '5. Current medications',
          icon: Icons.medication_outlined,
          bg: cardBg,
          border: border,
          child: summary.activeMedications.isEmpty
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.activeMedications
                      .map(
                        (m) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '• ${m.name}'
                            '${m.strength != null ? ' ${m.strength}' : ''}'
                            '${m.dose != null ? ' • ${m.dose}' : ''}'
                            '${m.frequency != null ? ' • ${m.frequency}' : ''}',
                            style: TextStyle(fontSize: 16, color: fg),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 6. Critical notes, major surgery, and ongoing treatment
        _EmgSection(
          title: '6. Notes, surgeries & ongoing treatment',
          icon: Icons.healing_outlined,
          bg: cardBg,
          border: border,
          child: summary.events.isEmpty && (p.notes == null || p.notes!.isEmpty)
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (p.notes != null && p.notes!.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          'Profile note: ${p.notes}',
                          style: TextStyle(fontSize: 16, color: fg),
                        ),
                      ),
                    ...summary.events.map(
                      (ev) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• [${ev.eventType.label}] ${ev.title}'
                          '${ev.eventDate != null ? ' (${ev.isApproximateDate ? 'approx. ' : ''}${ev.eventDate})' : ''}'
                          '${ev.notes != null ? ' — ${ev.notes}' : ''}',
                          style: TextStyle(fontSize: 16, color: fg),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 7. Primary doctor and emergency contacts with call actions
        _EmgSection(
          title: '7. Primary doctor & emergency contacts',
          icon: Icons.contact_phone_outlined,
          bg: cardBg,
          border: border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (summary.primaryDoctor != null) ...[
                Text(
                  'Primary doctor: ${summary.primaryDoctor!.name}'
                  '${summary.primaryDoctor!.specialty != null ? ' (${summary.primaryDoctor!.specialty})' : ''}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                if (summary.primaryDoctor!.phone != null) ...[
                  SelectableText(
                    summary.primaryDoctor!.phone!,
                    style: TextStyle(fontSize: 16, color: fg),
                  ),
                  const SizedBox(height: 6),
                  FilledButton.icon(
                    onPressed: () async {
                      final res = await OsHandoff.dialPhone(
                        summary.primaryDoctor!.phone!,
                      );
                      if (context.mounted) {
                        OsHandoff.showResultSnackBar(context, res);
                      }
                    },
                    icon: const Icon(Icons.call),
                    label: Text('Call ${summary.primaryDoctor!.name}'),
                  ),
                ],
                const Divider(height: 24),
              ],
              if (summary.emergencyContacts.isEmpty)
                Text(
                  'No emergency contacts saved.',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              else
                ...summary.emergencyContacts.map(
                  (c) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${c.name}${c.relationshipType != null ? ' (${c.relationshipType})' : ''}',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: fg,
                          ),
                        ),
                        SelectableText(
                          c.phone,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: fg,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Wrap(
                          spacing: AppTokens.space8,
                          children: [
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: AppTokens.emergencyRed,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: () async {
                                final res = await OsHandoff.dialPhone(c.phone);
                                if (context.mounted) {
                                  OsHandoff.showResultSnackBar(context, res);
                                }
                              },
                              icon: const Icon(Icons.call, size: 18),
                              label: const Text('Call'),
                            ),
                            OutlinedButton.icon(
                              onPressed: () async {
                                final res = await OsHandoff.sendSms(c.phone);
                                if (context.mounted) {
                                  OsHandoff.showResultSnackBar(context, res);
                                }
                              },
                              icon: const Icon(Icons.sms_outlined, size: 18),
                              label: const Text('Message'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 8. Insurance provider, helplines and policy shortcut
        _EmgSection(
          title: '8. Insurance & helplines',
          icon: Icons.health_and_safety_outlined,
          bg: cardBg,
          border: border,
          child: summary.insurancePolicies.isEmpty
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.insurancePolicies
                      .map(
                        (pol) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pol.provider,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: fg,
                                ),
                              ),
                              MaskedTextRow(
                                label: 'Policy number',
                                value: pol.policyNumber,
                              ),
                              if (pol.cashlessHelpline != null ||
                                  pol.helplinePhone != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: OutlinedButton.icon(
                                    onPressed: () async {
                                      final num =
                                          pol.cashlessHelpline ??
                                          pol.helplinePhone!;
                                      final res = await OsHandoff.dialPhone(
                                        num,
                                      );
                                      if (context.mounted) {
                                        OsHandoff.showResultSnackBar(
                                          context,
                                          res,
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.call, size: 18),
                                    label: Text(
                                      'Call ${pol.cashlessHelpline ?? pol.helplinePhone}',
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 9. Important documents, latest reports/prescriptions
        _EmgSection(
          title: '9. Recent documents',
          icon: Icons.folder_outlined,
          bg: cardBg,
          border: border,
          child: summary.recentDocuments.isEmpty
              ? Text(
                  'No documents saved.',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ...summary.recentDocuments.map(
                      (d) => Padding(
                        padding: const EdgeInsets.only(bottom: 6),
                        child: Text(
                          '• ${d.title} (${d.category.label}, ${d.fileExtension.toUpperCase()})',
                          style: TextStyle(fontSize: 16, color: fg),
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    OutlinedButton.icon(
                      onPressed: () =>
                          context.push('/documents?personId=${p.id}'),
                      icon: const Icon(Icons.folder_open_outlined, size: 18),
                      label: const Text('Open documents folder'),
                    ),
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.space12),

        // 10. Saved hospitals and directions handoff
        _EmgSection(
          title: '10. Saved hospitals',
          icon: Icons.local_hospital_outlined,
          bg: cardBg,
          border: border,
          child: summary.savedHospitals.isEmpty
              ? Text(
                  'No hospitals saved.',
                  style: TextStyle(fontSize: 16, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.savedHospitals.map((h) {
                    final phone = h.emergencyPhone ?? h.phone;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            h.name,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          if (h.address != null)
                            Text(
                              h.address!,
                              style: TextStyle(fontSize: 15, color: muted),
                            ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: AppTokens.space8,
                            children: [
                              if (phone != null)
                                OutlinedButton.icon(
                                  onPressed: () async {
                                    final res = await OsHandoff.dialPhone(
                                      phone,
                                    );
                                    if (context.mounted) {
                                      OsHandoff.showResultSnackBar(
                                        context,
                                        res,
                                      );
                                    }
                                  },
                                  icon: const Icon(Icons.call, size: 18),
                                  label: const Text('Call hospital'),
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
                                  label: const Text('Directions'),
                                ),
                            ],
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: AppTokens.space16),
        const DisclaimerBanner(text: AppConfig.medicalDisclaimer),
        const SizedBox(height: AppTokens.space24),
      ],
    );
  }
}

class _EmgCard extends StatelessWidget {
  const _EmgCard({required this.bg, required this.border, required this.child});

  final Color bg;
  final Color border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.cardPadding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: border, width: 2),
      ),
      child: child,
    );
  }
}

class _EmgSection extends StatelessWidget {
  const _EmgSection({
    required this.title,
    required this.icon,
    required this.bg,
    required this.border,
    required this.child,
  });

  final String title;
  final IconData icon;
  final Color bg;
  final Color border;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _EmgCard(
      bg: bg,
      border: border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 22, color: AppTokens.emergencyRed),
              const SizedBox(width: AppTokens.space8),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          child,
        ],
      ),
    );
  }
}
