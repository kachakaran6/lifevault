import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:share_plus/share_plus.dart';

import '../../app/providers.dart';
import '../../core/config/app_config.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/utils/os_handoff.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// High-contrast Emergency Mode: huge readable text (24sp+), fixed colours,
/// no settings or menus, top 3 essentials visible immediately without scrolling.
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
        appBar: const AppTopBar(
          title: 'EMERGENCY MODE',
          backgroundColor: AppTokens.emergencyRed,
          foregroundColor: Colors.white,
        ),
        body: const ErrorStateView(message: 'Could not load profiles.'),
      ),
      data: (profiles) {
        if (profiles.isEmpty) {
          return Scaffold(
            appBar: AppTopBar(
              title: 'EMERGENCY MODE',
              backgroundColor: AppTokens.emergencyRed,
              foregroundColor: Colors.white,
              actions: [
                TextButton(
                  onPressed: () => context.go('/home'),
                  child: const Text(
                    'Exit',
                    style: TextStyle(color: Colors.white, fontSize: 16),
                  ),
                ),
              ],
            ),
            body: EmptyState(
              icon: Icons.emergency_outlined,
              title: 'No profiles yet',
              message: 'Add a person first to use Emergency Mode.',
              actionLabel: 'Add person',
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
          appBar: AppTopBar(
            automaticallyImplyLeading: false,
            title: 'EMERGENCY MODE',
            backgroundColor: AppTokens.emergencyRed,
            foregroundColor: Colors.white,
            actions: [
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => context.go('/home'),
                icon: const Icon(Icons.close, color: Colors.white, size: 22),
                label: const Text(
                  'Exit',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          body: Column(
            children: [
              if (profiles.length > 1)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.screenPadding,
                    vertical: AppTokens.space8,
                  ),
                  color: Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF18181B)
                      : AppTokens.emergencyRedContainerLight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: profiles.map((p) {
                        final selected = p.id == selectedId;
                        return Padding(
                          padding: const EdgeInsets.only(
                            right: AppTokens.space8,
                          ),
                          child: AppFilterChip(
                            label: p.name,
                            selected: selected,
                            onSelected: () => context.go('/emergency/${p.id}'),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              Expanded(
                child: summaryAsync.when(
                  loading: () => const LoadingStateView(message: 'Loading...'),
                  error: (_, _) => const ErrorStateView(
                    message: 'Could not load emergency summary.',
                  ),
                  data: (summary) => _EmergencyBody(summary: summary),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _EmergencyBody extends StatelessWidget {
  const _EmergencyBody({required this.summary});
  final EmergencySummary summary;

  @override
  Widget build(BuildContext context) {
    final p = summary.profile;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final dob = p.dob != null ? DateTime.tryParse(p.dob!) : null;
    final age = AppFormatters.calculateAgeYears(dob) ?? p.approximateAge;

    final fg = isDark ? Colors.white : const Color(0xFF0A0A0A);
    final muted = isDark ? const Color(0xFFD4D4D8) : const Color(0xFF27272A);
    final cardBg = isDark ? const Color(0xFF18181B) : const Color(0xFFF8FAFC);
    final border = isDark ? const Color(0xFF52525B) : const Color(0xFFCBD5E1);
    final alertBg = isDark
        ? AppTokens.emergencyRedContainerDark
        : AppTokens.emergencyRedContainerLight;

    return ListView(
      padding: const EdgeInsets.all(AppTokens.screenPadding),
      children: [
        // 1. NAME (huge, immediately visible)
        _HighContrastCard(
          bg: cardBg,
          border: AppTokens.emergencyRed,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                p.name,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                  color: fg,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              Text(
                [
                  if (dob != null)
                    '${AppFormatters.formatDate(dob)}${age != null ? ' ($age yrs)' : ''}'
                  else if (age != null)
                    'Approx. $age yrs'
                  else
                    'Age: Not provided',
                  if (p.gender != null) p.gender!,
                ].join(' · '),
                style: TextStyle(fontSize: 16, color: muted),
              ),
              const SizedBox(height: 2),
              Text(
                'Updated ${AppFormatters.formatIsoDate(p.updatedAt)}',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 2. BLOOD GROUP (huge 28sp)
        _HighContrastCard(
          bg: alertBg,
          border: AppTokens.emergencyRed,
          child: Row(
            children: [
              const Icon(
                Icons.bloodtype_outlined,
                size: 36,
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
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: muted,
                      ),
                    ),
                    Text(
                      p.isBloodGroupKnown
                          ? p.bloodGroup
                          : 'Unknown / Not tested',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        color: fg,
                      ),
                    ),
                    if (p.isBloodGroupKnown)
                      Text(
                        p.bloodGroupConfirmed
                            ? 'Confirmed by user'
                            : 'User-entered',
                        style: TextStyle(fontSize: 14, color: muted),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 3. ALLERGIES (top 3 visible without scrolling)
        _HighContrastCard(
          bg: summary.allergies.isNotEmpty ? alertBg : cardBg,
          border: summary.allergies.isNotEmpty
              ? AppTokens.emergencyRed
              : border,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'ALLERGIES',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: AppTokens.emergencyRed,
                ),
              ),
              const SizedBox(height: AppTokens.space4),
              if (summary.allergies.isEmpty)
                Text(
                  p.allergyStatus == AllergyStatus.confirmedNone
                      ? 'No known allergies (confirmed)'
                      : 'Unknown / Not recorded',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                )
              else
                ...summary.allergies.map(
                  (a) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Text(
                      '${a.substance} (${a.severity.label})'
                      '${a.reaction != null ? ' — ${a.reaction}' : ''}',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 4. CONDITIONS
        _EmergencySection(
          title: 'CONDITIONS',
          bg: cardBg,
          border: border,
          fg: fg,
          muted: muted,
          child: summary.conditions.isEmpty
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 18, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.conditions
                      .map(
                        (c) => Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '• ${c.name} (${c.status.label})',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 5. CURRENT MEDICINES
        _EmergencySection(
          title: 'CURRENT MEDICINES',
          bg: cardBg,
          border: border,
          fg: fg,
          muted: muted,
          child: summary.activeMedications.isEmpty
              ? Text(
                  'Not provided',
                  style: TextStyle(fontSize: 18, color: muted),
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
                            '${m.dose != null ? ' · ${m.dose}' : ''}'
                            '${m.frequency != null ? ' · ${m.frequency}' : ''}',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: fg,
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 6. EMERGENCY CONTACTS (big one-tap Call & SMS)
        _EmergencySection(
          title: 'EMERGENCY CONTACTS',
          bg: cardBg,
          border: border,
          fg: fg,
          muted: muted,
          child: summary.emergencyContacts.isEmpty
              ? Text(
                  'No emergency contacts saved.',
                  style: TextStyle(fontSize: 18, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: summary.emergencyContacts.map((c) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.space16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${c.name}'
                            '${c.relationshipType != null ? ' (${c.relationshipType})' : ''}',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          SelectableText(
                            c.phone,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                          const SizedBox(height: AppTokens.space8),
                          Row(
                            children: [
                              Expanded(
                                child: PrimaryButton(
                                  label: 'Call',
                                  icon: Icons.call_outlined,
                                  height: AppTokens.emergencyActionHeight,
                                  backgroundColor: AppTokens.emergencyRed,
                                  foregroundColor: Colors.white,
                                  onPressed: () async {
                                    final res = await OsHandoff.dialPhone(
                                      c.phone,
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
                              const SizedBox(width: AppTokens.space8),
                              Expanded(
                                child: SecondaryButton(
                                  label: 'SMS',
                                  icon: Icons.sms_outlined,
                                  height: AppTokens.emergencyActionHeight,
                                  foregroundColor: fg,
                                  borderColor: border,
                                  onPressed: () async {
                                    final res = await OsHandoff.sendSms(
                                      c.phone,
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
                  }).toList(),
                ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 7. PREFERRED HOSPITAL
        _EmergencySection(
          title: 'PREFERRED HOSPITAL',
          bg: cardBg,
          border: border,
          fg: fg,
          muted: muted,
          child: summary.savedHospitals.isEmpty
              ? Text(
                  'No hospitals saved.',
                  style: TextStyle(fontSize: 18, color: muted),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: summary.savedHospitals.map((h) {
                    final phone = h.emergencyPhone ?? h.phone;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.space12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            h.name,
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          if (h.address != null)
                            Text(
                              h.address!,
                              style: TextStyle(fontSize: 16, color: muted),
                            ),
                          const SizedBox(height: AppTokens.space8),
                          Row(
                            children: [
                              if (phone != null)
                                Expanded(
                                  child: PrimaryButton(
                                    label: 'Call',
                                    icon: Icons.call_outlined,
                                    height: AppTokens.emergencyActionHeight,
                                    backgroundColor: AppTokens.emergencyRed,
                                    foregroundColor: Colors.white,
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
                                  ),
                                ),
                              if (phone != null &&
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
                                    height: AppTokens.emergencyActionHeight,
                                    foregroundColor: fg,
                                    borderColor: border,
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
                  }).toList(),
                ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // Additional PRD details kept cleanly below the core essentials
        if (summary.primaryDoctor != null) ...[
          _EmergencySection(
            title: 'PRIMARY DOCTOR',
            bg: cardBg,
            border: border,
            fg: fg,
            muted: muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  summary.primaryDoctor!.name,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                ),
                if (summary.primaryDoctor!.phone != null) ...[
                  SelectableText(
                    summary.primaryDoctor!.phone!,
                    style: TextStyle(fontSize: 18, color: muted),
                  ),
                  const SizedBox(height: AppTokens.space8),
                  SecondaryButton(
                    label: 'Call doctor',
                    icon: Icons.call_outlined,
                    foregroundColor: fg,
                    borderColor: border,
                    onPressed: () async {
                      final res = await OsHandoff.dialPhone(
                        summary.primaryDoctor!.phone!,
                      );
                      if (context.mounted) {
                        OsHandoff.showResultSnackBar(context, res);
                      }
                    },
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),
        ],

        if (summary.events.isNotEmpty ||
            (p.notes != null && p.notes!.isNotEmpty)) ...[
          _EmergencySection(
            title: 'NOTES & SURGERIES',
            bg: cardBg,
            border: border,
            fg: fg,
            muted: muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (p.notes != null && p.notes!.isNotEmpty)
                  Text(p.notes!, style: TextStyle(fontSize: 18, color: fg)),
                ...summary.events.map(
                  (ev) => Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '• ${ev.eventType.label}: ${ev.title}',
                      style: TextStyle(fontSize: 18, color: fg),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),
        ],

        if (summary.insurancePolicies.isNotEmpty) ...[
          _EmergencySection(
            title: 'INSURANCE',
            bg: cardBg,
            border: border,
            fg: fg,
            muted: muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: summary.insurancePolicies
                  .map(
                    (pol) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            pol.provider,
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          MaskedTextRow(
                            label: 'Policy number',
                            value: pol.policyNumber,
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),
        ],

        if (summary.recentDocuments.isNotEmpty) ...[
          _EmergencySection(
            title: 'RECENT DOCUMENTS',
            bg: cardBg,
            border: border,
            fg: fg,
            muted: muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...summary.recentDocuments.map(
                  (d) => Text(
                    '• ${d.title} (${d.category.label})',
                    style: TextStyle(fontSize: 18, color: fg),
                  ),
                ),
                const SizedBox(height: AppTokens.space8),
                SecondaryButton(
                  label: 'Open documents',
                  icon: Icons.folder_outlined,
                  foregroundColor: fg,
                  borderColor: border,
                  onPressed: () => context.push('/documents?personId=${p.id}'),
                ),
              ],
            ),
          ),
          const SizedBox(height: AppTokens.cardGap),
        ],

        const DisclaimerBanner(
          compact: true,
          text: AppConfig.medicalDisclaimer,
        ),
        const SizedBox(height: AppTokens.space12),
        SecondaryButton(
          label: 'Share emergency summary',
          icon: Icons.share_outlined,
          foregroundColor: fg,
          borderColor: border,
          onPressed: () {
            final buf = StringBuffer()
              ..writeln('EMERGENCY SUMMARY — ${p.name}')
              ..writeln(
                'Blood group: ${p.isBloodGroupKnown ? p.bloodGroup : 'Unknown / Not tested'}',
              )
              ..writeln(
                'Allergies: ${summary.allergies.isEmpty ? (p.allergyStatus == AllergyStatus.confirmedNone ? 'No known allergies' : 'Unknown / Not recorded') : summary.allergies.map((a) => '${a.substance} (${a.severity.label})').join(', ')}',
              );
            if (summary.conditions.isNotEmpty) {
              buf.writeln(
                'Conditions: ${summary.conditions.map((c) => c.name).join(', ')}',
              );
            }
            if (summary.activeMedications.isNotEmpty) {
              buf.writeln(
                'Medicines: ${summary.activeMedications.map((m) => m.name).join(', ')}',
              );
            }
            if (summary.emergencyContacts.isNotEmpty) {
              buf.writeln(
                'Emergency contacts: ${summary.emergencyContacts.map((c) => '${c.name} (${c.phone})').join(', ')}',
              );
            }
            if (summary.savedHospitals.isNotEmpty) {
              buf.writeln('Hospital: ${summary.savedHospitals.first.name}');
            }
            buf.writeln(
              '\nUser-entered via LifeVault. Confirm details where possible.',
            );
            SharePlus.instance.share(
              ShareParams(
                text: buf.toString(),
                subject: 'Emergency Summary — ${p.name}',
              ),
            );
          },
        ),
        const SizedBox(height: AppTokens.space16),
      ],
    );
  }
}

class _HighContrastCard extends StatelessWidget {
  const _HighContrastCard({
    required this.bg,
    required this.border,
    required this.child,
  });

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

class _EmergencySection extends StatelessWidget {
  const _EmergencySection({
    required this.title,
    required this.bg,
    required this.border,
    required this.fg,
    required this.muted,
    required this.child,
  });

  final String title;
  final Color bg;
  final Color border;
  final Color fg;
  final Color muted;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return _HighContrastCard(
      bg: bg,
      border: border,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.4,
              color: muted,
            ),
          ),
          const SizedBox(height: AppTokens.space8),
          child,
        ],
      ),
    );
  }
}
