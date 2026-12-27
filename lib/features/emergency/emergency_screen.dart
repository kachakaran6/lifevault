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

/// High-contrast Emergency Mode: huge readable text, fixed semantic colours,
/// no settings or menus, top 3 essentials visible immediately without scrolling.
class EmergencyScreen extends ConsumerWidget {
  const EmergencyScreen({super.key, this.personId});

  final String? personId;

  AppTopBar _emergencyBar(BuildContext context) {
    return AppTopBar(
      automaticallyImplyLeading: false,
      showBottomBorder: false,
      title: 'EMERGENCY MODE',
      backgroundColor: AppTokens.emergencyRed,
      foregroundColor: Colors.white,
      titleWidget: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emergency_outlined, color: Colors.white, size: 22),
          SizedBox(width: AppTokens.space8),
          Flexible(
            child: Text(
              'EMERGENCY MODE',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.5,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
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
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profilesAsync = ref.watch(profilesProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final pageBg = isDark ? const Color(0xFF09090B) : const Color(0xFFF8FAFC);

    return profilesAsync.when(
      loading: () => const Scaffold(
        body: LoadingStateView(message: 'Loading emergency summary...'),
      ),
      error: (_, _) => Scaffold(
        backgroundColor: pageBg,
        appBar: _emergencyBar(context),
        body: const ErrorStateView(message: 'Could not load profiles.'),
      ),
      data: (profiles) {
        if (profiles.isEmpty) {
          return Scaffold(
            backgroundColor: pageBg,
            appBar: _emergencyBar(context),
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
          backgroundColor: pageBg,
          appBar: _emergencyBar(context),
          body: Column(
            children: [
              if (profiles.length > 1)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppTokens.screenPadding,
                    vertical: AppTokens.space12,
                  ),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF18181B) : Colors.white,
                    border: Border(
                      bottom: BorderSide(
                        color: isDark
                            ? const Color(0xFF27272A)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                  ),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: profiles.map((p) {
                        final selected = p.id == selectedId;
                        return Padding(
                          padding: const EdgeInsets.only(
                            right: AppTokens.space8,
                          ),
                          child: _EmergencyProfilePill(
                            label: p.name,
                            selected: selected,
                            isDark: isDark,
                            onTap: () => context.go('/emergency/${p.id}'),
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

class _EmergencyProfilePill extends StatelessWidget {
  const _EmergencyProfilePill({
    required this.label,
    required this.selected,
    required this.isDark,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final bool isDark;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bg = selected
        ? (isDark ? Colors.white : const Color(0xFF0F172A))
        : (isDark ? const Color(0xFF27272A) : const Color(0xFFF1F5F9));
    final fg = selected
        ? (isDark ? const Color(0xFF09090B) : Colors.white)
        : (isDark ? Colors.white : const Color(0xFF0F172A));

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 42),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.space16,
              vertical: AppTokens.space8,
            ),
            child: Center(
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: fg,
                ),
              ),
            ),
          ),
        ),
      ),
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
    final muted = isDark ? const Color(0xFFD4D4D8) : const Color(0xFF334155);
    final cardBg = isDark ? const Color(0xFF18181B) : Colors.white;
    final border = isDark ? const Color(0xFF3F3F46) : const Color(0xFFCBD5E1);
    final alertBg = isDark
        ? AppTokens.emergencyRedContainerDark
        : AppTokens.emergencyRedContainerLight;
    final greenBg = isDark ? AppTokens.careGreenDark : AppTokens.careGreenLight;

    return ListView(
      padding: const EdgeInsets.all(AppTokens.screenPadding),
      children: [
        // 1. NAME (huge, immediately visible, clean left red accent stripe)
        Container(
          width: double.infinity,
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(AppTokens.radiusLg),
            border: Border.all(color: border, width: 1.5),
          ),
          clipBehavior: Clip.antiAlias,
          child: IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(width: 6, color: AppTokens.emergencyRed),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(AppTokens.cardPadding),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.name,
                          style: TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w800,
                            height: 1.15,
                            letterSpacing: -0.4,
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
                            if (p.gender != null && p.gender!.isNotEmpty)
                              p.gender!,
                          ].join(' · '),
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w500,
                            color: muted,
                          ),
                        ),
                        const SizedBox(height: AppTokens.space4),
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
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 2. BLOOD GROUP (high-contrast pill badge)
        _HighContrastCard(
          bg: p.isBloodGroupKnown ? alertBg : cardBg,
          border: p.isBloodGroupKnown ? AppTokens.emergencyRed : border,
          borderWidth: p.isBloodGroupKnown ? 2 : 1.5,
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppTokens.space16,
                  vertical: AppTokens.space12,
                ),
                decoration: BoxDecoration(
                  color: p.isBloodGroupKnown
                      ? AppTokens.emergencyRed
                      : (isDark
                            ? const Color(0xFF27272A)
                            : const Color(0xFFE2E8F0)),
                  borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                ),
                child: Text(
                  p.isBloodGroupKnown ? p.bloodGroup : '?',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.w900,
                    color: p.isBloodGroupKnown ? Colors.white : fg,
                  ),
                ),
              ),
              const SizedBox(width: AppTokens.space16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'BLOOD GROUP',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        color: p.isBloodGroupKnown
                            ? AppTokens.emergencyRed
                            : muted,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.isBloodGroupKnown
                          ? (p.bloodGroupConfirmed
                                ? 'Confirmed by user'
                                : 'User-entered')
                          : 'Unknown / Not tested',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 3. ALLERGIES (top 3 essentials visible immediately)
        _HighContrastCard(
          bg: summary.allergies.isNotEmpty
              ? alertBg
              : (p.allergyStatus == AllergyStatus.confirmedNone
                    ? greenBg
                    : cardBg),
          border: summary.allergies.isNotEmpty
              ? AppTokens.emergencyRed
              : (p.allergyStatus == AllergyStatus.confirmedNone
                    ? AppTokens.careGreen
                    : border),
          borderWidth: summary.allergies.isNotEmpty ? 2 : 1.5,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    summary.allergies.isNotEmpty
                        ? Icons.warning_amber_rounded
                        : (p.allergyStatus == AllergyStatus.confirmedNone
                              ? Icons.check_circle_outline
                              : Icons.help_outline),
                    size: 20,
                    color: summary.allergies.isNotEmpty
                        ? AppTokens.emergencyRed
                        : (p.allergyStatus == AllergyStatus.confirmedNone
                              ? AppTokens.careGreen
                              : muted),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  Text(
                    'ALLERGIES',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: summary.allergies.isNotEmpty
                          ? AppTokens.emergencyRed
                          : (p.allergyStatus == AllergyStatus.confirmedNone
                                ? AppTokens.careGreen
                                : muted),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppTokens.space8),
              if (summary.allergies.isEmpty)
                Text(
                  p.allergyStatus == AllergyStatus.confirmedNone
                      ? 'No known allergies (confirmed)'
                      : 'Unknown / Not recorded',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.w700,
                    color: fg,
                  ),
                )
              else
                ...summary.allergies.asMap().entries.map((entry) {
                  final a = entry.value;
                  final isLast = entry.key == summary.allergies.length - 1;
                  return Padding(
                    padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: AppTokens.space8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              a.substance,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w800,
                                color: fg,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppTokens.emergencyRed,
                                borderRadius: BorderRadius.circular(
                                  AppTokens.radiusSm,
                                ),
                              ),
                              child: Text(
                                a.severity.label.toUpperCase(),
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (a.reaction != null && a.reaction!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            'Reaction: ${a.reaction}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: muted,
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 4. CONDITIONS
        _EmergencySection(
          title: 'CONDITIONS',
          icon: Icons.monitor_heart_outlined,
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
                              fontSize: 19,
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
          icon: Icons.medication_outlined,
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
                              fontSize: 19,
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
          icon: Icons.contact_phone_outlined,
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
                  children: summary.emergencyContacts.asMap().entries.map((
                    entry,
                  ) {
                    final c = entry.value;
                    final isLast =
                        entry.key == summary.emergencyContacts.length - 1;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: isLast ? 0 : AppTokens.space16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            '${c.name}'
                            '${c.relationshipType != null ? ' (${c.relationshipType})' : ''}',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w700,
                              color: fg,
                            ),
                          ),
                          SelectableText(
                            c.phone,
                            style: TextStyle(
                              fontSize: 19,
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
                          if (!isLast) ...[
                            const SizedBox(height: AppTokens.space16),
                            Divider(color: border),
                          ],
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
          icon: Icons.local_hospital_outlined,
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
                  children: summary.savedHospitals.asMap().entries.map((entry) {
                    final h = entry.value;
                    final isLast =
                        entry.key == summary.savedHospitals.length - 1;
                    final phone = h.emergencyPhone ?? h.phone;
                    return Padding(
                      padding: EdgeInsets.only(
                        bottom: isLast ? 0 : AppTokens.space12,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            h.name,
                            style: TextStyle(
                              fontSize: 21,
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
                          if (!isLast) ...[
                            const SizedBox(height: AppTokens.space12),
                            Divider(color: border),
                          ],
                        ],
                      ),
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: AppTokens.cardGap),

        // 8. PRIMARY DOCTOR
        if (summary.primaryDoctor != null) ...[
          _EmergencySection(
            title: 'PRIMARY DOCTOR',
            icon: Icons.medical_services_outlined,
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

        // 9. NOTES & SURGERIES
        if (summary.events.isNotEmpty ||
            (p.notes != null && p.notes!.isNotEmpty)) ...[
          _EmergencySection(
            title: 'NOTES & SURGERIES',
            icon: Icons.healing_outlined,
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

        // 10. INSURANCE
        if (summary.insurancePolicies.isNotEmpty) ...[
          _EmergencySection(
            title: 'INSURANCE',
            icon: Icons.health_and_safety_outlined,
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

        // 11. RECENT DOCUMENTS
        if (summary.recentDocuments.isNotEmpty) ...[
          _EmergencySection(
            title: 'RECENT DOCUMENTS',
            icon: Icons.folder_outlined,
            bg: cardBg,
            border: border,
            fg: fg,
            muted: muted,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ...summary.recentDocuments.map(
                  (d) => Padding(
                    padding: const EdgeInsets.only(bottom: 4),
                    child: Text(
                      '• ${d.title} (${d.category.label})',
                      style: TextStyle(fontSize: 18, color: fg),
                    ),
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
    this.borderWidth = 1.5,
  });

  final Color bg;
  final Color border;
  final Widget child;
  final double borderWidth;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppTokens.cardPadding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        border: Border.all(color: border, width: borderWidth),
      ),
      child: child,
    );
  }
}

class _EmergencySection extends StatelessWidget {
  const _EmergencySection({
    required this.title,
    required this.icon,
    required this.bg,
    required this.border,
    required this.fg,
    required this.muted,
    required this.child,
  });

  final String title;
  final IconData icon;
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
          Row(
            children: [
              Icon(icon, size: 18, color: muted),
              const SizedBox(width: AppTokens.space8),
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.6,
                  color: muted,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space12),
          child,
        ],
      ),
    );
  }
}
