import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/theme/app_theme.dart';
import 'package:lifevault/core/widgets/common_widgets.dart';
import 'package:lifevault/core/widgets/journey_widgets.dart';

void main() {
  testWidgets('MaskedTextRow hides identifier by default and toggles reveal', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: const Scaffold(
          body: MaskedTextRow(label: 'Policy number', value: 'POL-98765432'),
        ),
      ),
    );

    expect(find.text('••••••••5432'), findsOneWidget);
    expect(find.text('POL-98765432'), findsNothing);

    await tester.tap(find.text('Reveal'));
    await tester.pump();
    expect(find.text('POL-98765432'), findsOneWidget);

    await tester.tap(find.text('Hide'));
    await tester.pump();
    expect(find.text('••••••••5432'), findsOneWidget);
  });

  testWidgets(
    'DisclaimerBanner renders plain footer text without warning box',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            accent: AppAccentId.ocean,
          ),
          home: const Scaffold(body: DisclaimerBanner()),
        ),
      );

      expect(find.textContaining('does not diagnose'), findsOneWidget);
      expect(find.byIcon(Icons.info_outline), findsNothing);
    },
  );

  testWidgets('StatusChip always renders icon and label together', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.forest,
        ),
        home: const Scaffold(
          body: StatusChip(icon: Icons.bloodtype_outlined, label: 'O+'),
        ),
      ),
    );

    expect(find.byIcon(Icons.bloodtype_outlined), findsOneWidget);
    expect(find.text('O+'), findsOneWidget);
  });

  testWidgets('TileButton displays icon and title only', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: Scaffold(
          body: TileButton(
            icon: Icons.folder_outlined,
            title: 'Documents',
            onTap: () {},
          ),
        ),
      ),
    );

    expect(find.byIcon(Icons.folder_outlined), findsOneWidget);
    expect(find.text('Documents'), findsOneWidget);
  });

  testWidgets('EmptyState renders one primary action button', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: Scaffold(
          body: EmptyState(
            icon: Icons.local_hospital_outlined,
            title: 'No hospitals saved yet',
            message: 'Add nearby hospitals for offline access.',
            actionLabel: 'Add hospital',
            onAction: () {},
          ),
        ),
      ),
    );

    expect(find.text('No hospitals saved yet'), findsOneWidget);
    expect(find.byType(PrimaryButton), findsOneWidget);
  });

  testWidgets('SettingRow renders title, description, and switch', (
    tester,
  ) async {
    var value = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: StatefulBuilder(
          builder: (context, setState) => Scaffold(
            body: SettingRow(
              title: 'PIN app lock',
              subtitle: 'Require PIN to open LifeVault',
              switchValue: value,
              onSwitchChanged: (v) => setState(() => value = v),
            ),
          ),
        ),
      ),
    );

    expect(find.text('PIN app lock'), findsOneWidget);
    expect(find.text('Require PIN to open LifeVault'), findsOneWidget);
    await tester.tap(find.byType(Switch));
    await tester.pump();
    expect(value, isTrue);
  });

  testWidgets(
    'Journey widgets: DoDontCard, ChecklistTile, HelpSheet render cleanly',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(
            brightness: Brightness.light,
            accent: AppAccentId.ocean,
          ),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const DoDontCard(
                    title: 'DO',
                    bullets: ['Add one profile'],
                    isDo: true,
                  ),
                  ChecklistTile(
                    title: '1. Create your first profile',
                    done: true,
                    onTap: () {},
                  ),
                  const HelpSheet(
                    title: 'Documents',
                    help: (
                      what: 'Encrypted folder',
                      add: 'Latest report',
                      dont: 'Rely on WhatsApp',
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      expect(find.text('DO'), findsOneWidget);
      expect(find.text('Add one profile'), findsOneWidget);
      expect(find.text('1. Create your first profile'), findsOneWidget);
      expect(find.text('What is this?'), findsOneWidget);
      expect(find.text('Encrypted folder'), findsOneWidget);
    },
  );

  testWidgets('HeroEmergencyButton, IconBadge, and BrandLogo render cleanly', (
    tester,
  ) async {
    var tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: Scaffold(
          body: Column(
            children: [
              const BrandLogo(horizontal: true),
              const IconBadge(icon: Icons.folder_outlined),
              const SectionEyebrow('Quick access'),
              HeroEmergencyButton(onPressed: () => tapped = true),
            ],
          ),
        ),
      ),
    );

    expect(find.text('LifeVault'), findsOneWidget);
    expect(find.text('QUICK ACCESS'), findsOneWidget);
    expect(find.text('EMERGENCY MODE'), findsOneWidget);
    await tester.tap(find.text('EMERGENCY MODE'));
    await tester.pump();
    expect(tapped, isTrue);
  });

  testWidgets('showAppFormSheet opens and validates inline before closing', (
    tester,
  ) async {
    final ctrl = TextEditingController();
    String? error;
    String? submitted;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(
          brightness: Brightness.light,
          accent: AppAccentId.ocean,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                submitted = await showAppFormSheet<String>(
                  context,
                  title: 'Add item',
                  primaryLabel: 'Save',
                  builder: (ctx, setState) => TextField(
                    controller: ctrl,
                    decoration: InputDecoration(
                      labelText: 'Title *',
                      errorText: error,
                    ),
                  ),
                  onSubmit: (ctx, setState) => () {
                    if (ctrl.text.trim().isEmpty) {
                      setState(() => error = 'Required field');
                      return;
                    }
                    Navigator.of(ctx).pop(ctrl.text.trim());
                  },
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    expect(find.text('Add item'), findsOneWidget);

    await tester.tap(find.text('Save'));
    await tester.pump();
    expect(find.text('Required field'), findsOneWidget);

    await tester.enterText(find.byType(TextField), 'Penicillin');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();
    expect(submitted, 'Penicillin');
  });
}
