import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/utils/formatters.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';
import '../../l10n/app_strings.dart';

/// Create or edit a person profile (grouped sections, quick relationship pills).
class ProfileFormScreen extends ConsumerStatefulWidget {
  const ProfileFormScreen({super.key, this.existingProfileId});

  final String? existingProfileId;

  @override
  ConsumerState<ProfileFormScreen> createState() => _ProfileFormScreenState();
}

class _ProfileFormScreenState extends ConsumerState<ProfileFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _ageCtrl = TextEditingController();
  final _genderCtrl = TextEditingController();
  final _heightCtrl = TextEditingController();
  final _weightCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _relationshipCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  static const _quickRelationships = ['Self', 'Spouse', 'Parent', 'Child'];

  DateTime? _dob;
  String _bloodGroup = kBloodGroups.first;
  bool _bloodGroupConfirmed = false;
  PersonProfile? _existing;
  bool _loading = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.existingProfileId != null) {
      _loadExisting();
    }
  }

  Future<void> _loadExisting() async {
    setState(() => _loading = true);
    final p = await ref
        .read(repositoryProvider)
        .getProfileById(widget.existingProfileId!);
    if (!mounted) return;
    if (p != null) {
      _existing = p;
      _nameCtrl.text = p.name;
      _dob = p.dob != null ? DateTime.tryParse(p.dob!) : null;
      _ageCtrl.text = p.approximateAge?.toString() ?? '';
      _genderCtrl.text = p.gender ?? '';
      _bloodGroup = kBloodGroups.contains(p.bloodGroup)
          ? p.bloodGroup
          : kBloodGroups.first;
      _bloodGroupConfirmed = p.bloodGroupConfirmed;
      _heightCtrl.text = p.heightCm != null
          ? (p.heightCm! / 30.48).toStringAsFixed(1)
          : '';
      _weightCtrl.text = p.weightKg?.toString() ?? '';
      _addressCtrl.text = p.address ?? '';
      _relationshipCtrl.text = p.relationship ?? '';
      _notesCtrl.text = p.notes ?? '';
    }
    setState(() => _loading = false);
  }

  Future<void> _pickDob() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dob ?? DateTime(now.year - 30),
      firstDate: DateTime(1900),
      lastDate: now,
    );
    if (picked != null && mounted) {
      setState(() {
        _dob = picked;
        _ageCtrl.clear();
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);

    try {
      final repo = ref.read(repositoryProvider);
      final dobIso = _dob?.toIso8601String().split('T').first;
      final approxAge = _dob == null
          ? int.tryParse(_ageCtrl.text.trim())
          : null;
      final heightFt = double.tryParse(_heightCtrl.text.trim());
      final height = heightFt != null ? (heightFt * 30.48) : null;
      final weight = double.tryParse(_weightCtrl.text.trim());
      final bloodConfirmed =
          _bloodGroup != kBloodGroups.first && _bloodGroupConfirmed;

      PersonProfile saved;
      if (_existing == null) {
        saved = await repo.createProfile(
          name: _nameCtrl.text,
          dob: dobIso,
          approximateAge: approxAge,
          gender: _genderCtrl.text,
          bloodGroup: _bloodGroup,
          bloodGroupConfirmed: bloodConfirmed,
          heightCm: height,
          weightKg: weight,
          address: _addressCtrl.text,
          relationship: _relationshipCtrl.text,
          notes: _notesCtrl.text,
        );
      } else {
        final now = DateTime.now().toUtc().toIso8601String();
        saved = await repo.saveProfile(
          _existing!.copyWith(
            name: _nameCtrl.text.trim(),
            dob: dobIso,
            approximateAge: approxAge,
            gender: _genderCtrl.text.trim(),
            bloodGroup: _bloodGroup,
            bloodGroupConfirmed: bloodConfirmed,
            heightCm: height,
            weightKg: weight,
            vitalsUpdatedAt:
                (height != _existing!.heightCm || weight != _existing!.weightKg)
                ? now
                : _existing!.vitalsUpdatedAt,
            address: _addressCtrl.text.trim(),
            relationship: _relationshipCtrl.text.trim(),
            notes: _notesCtrl.text.trim(),
          ),
        );
      }

      ref.read(dataRevisionProvider.notifier).bump();
      ref.read(playEcosystemProvider).maybeRequestInAppReview(hasEngaged: true);
      if (!mounted) return;
      context.go('/profiles/${saved.id}');
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Could not save profile: $e')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _ageCtrl.dispose();
    _genderCtrl.dispose();
    _heightCtrl.dispose();
    _weightCtrl.dispose();
    _addressCtrl.dispose();
    _relationshipCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.existingProfileId != null;
    return Scaffold(
      appBar: AppTopBar(title: isEdit ? 'Edit profile' : 'Create profile'),
      body: _loading
          ? const LoadingStateView()
          : Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(AppTokens.screenPadding),
                children: [
                  const SectionEyebrow('Identity'),
                  const SizedBox(height: AppTokens.space8),
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        TextFormField(
                          controller: _nameCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Full name *',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Please enter the person’s full name.'
                              : null,
                        ),
                        const SizedBox(height: AppTokens.space16),
                        TextFormField(
                          controller: _relationshipCtrl,
                          textCapitalization: TextCapitalization.words,
                          decoration: const InputDecoration(
                            labelText: 'Relationship (optional)',
                            hintText: 'e.g. Self, Mother, Child',
                            prefixIcon: Icon(Icons.family_restroom_outlined),
                          ),
                          onChanged: (_) => setState(() {}),
                        ),
                        const SizedBox(height: AppTokens.space8),
                        Wrap(
                          spacing: AppTokens.space8,
                          runSpacing: AppTokens.space8,
                          children: _quickRelationships.map((rel) {
                            final selected =
                                _relationshipCtrl.text.trim().toLowerCase() ==
                                rel.toLowerCase();
                            return ChoiceChip(
                              label: Text(rel),
                              selected: selected,
                              onSelected: (_) => setState(() {
                                _relationshipCtrl.text = rel;
                              }),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: AppTokens.space16),
                        Row(
                          children: [
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: _pickDob,
                                icon: const Icon(Icons.calendar_today_outlined),
                                label: Text(
                                  _dob == null
                                      ? 'Date of birth'
                                      : AppFormatters.formatDate(_dob),
                                ),
                              ),
                            ),
                            if (_dob != null)
                              IconButton(
                                tooltip: 'Clear date of birth',
                                onPressed: () => setState(() => _dob = null),
                                icon: const Icon(Icons.clear),
                              ),
                          ],
                        ),
                        if (_dob == null) ...[
                          const SizedBox(height: AppTokens.space12),
                          TextFormField(
                            controller: _ageCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Approximate age (if DOB unknown)',
                              prefixIcon: Icon(Icons.cake_outlined),
                            ),
                          ),
                        ],
                        const SizedBox(height: AppTokens.space12),
                        TextFormField(
                          controller: _genderCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Gender (optional)',
                            prefixIcon: Icon(Icons.badge_outlined),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),

                  const SectionEyebrow('Blood group & vitals'),
                  const SizedBox(height: AppTokens.space8),
                  InfoCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: _bloodGroup,
                          decoration: const InputDecoration(
                            labelText: 'Blood group',
                            helperText: AppStrings.helpBloodGroup,
                            prefixIcon: Icon(Icons.bloodtype_outlined),
                          ),
                          items: kBloodGroups
                              .map(
                                (bg) => DropdownMenuItem(
                                  value: bg,
                                  child: Text(bg),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v == null) return;
                            setState(() {
                              _bloodGroup = v;
                              if (v == kBloodGroups.first) {
                                _bloodGroupConfirmed = false;
                              }
                            });
                          },
                        ),
                        if (_bloodGroup != kBloodGroups.first) ...[
                          const SizedBox(height: AppTokens.space8),
                          CheckboxListTile(
                            value: _bloodGroupConfirmed,
                            onChanged: (v) => setState(
                              () => _bloodGroupConfirmed = v ?? false,
                            ),
                            contentPadding: EdgeInsets.zero,
                            title: const Text(
                              'Confirmed from lab report / card',
                            ),
                            subtitle: const Text(
                              'Leave unchecked if entered from memory.',
                            ),
                          ),
                        ],
                        const SizedBox(height: AppTokens.space12),
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _heightCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Height (ft)',
                                  hintText: 'e.g. 5.6',
                                  helperText: 'Decimal ft (5.5 ≈ 5\'6")',
                                ),
                              ),
                            ),
                            const SizedBox(width: AppTokens.space12),
                            Expanded(
                              child: TextFormField(
                                controller: _weightCtrl,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                      decimal: true,
                                    ),
                                decoration: const InputDecoration(
                                  labelText: 'Weight (kg)',
                                  hintText: 'e.g. 68',
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),

                  const SectionEyebrow('Address & notes'),
                  const SizedBox(height: AppTokens.space8),
                  InfoCard(
                    child: Column(
                      children: [
                        TextFormField(
                          controller: _addressCtrl,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'Home address / area (optional)',
                            prefixIcon: Icon(Icons.home_outlined),
                          ),
                        ),
                        const SizedBox(height: AppTokens.space12),
                        TextFormField(
                          controller: _notesCtrl,
                          maxLines: 3,
                          decoration: const InputDecoration(
                            labelText: 'Notes / authority note (optional)',
                            helperText:
                                'Remind yourself to have permission or guardian authority for another person’s records.',
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space24),
                  PrimaryButton(
                    label: _saving ? 'Saving...' : 'Save profile',
                    icon: Icons.save_outlined,
                    onPressed: _saving ? null : _save,
                  ),
                  const SizedBox(height: AppTokens.space16),
                ],
              ),
            ),
    );
  }
}
