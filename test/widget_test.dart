import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifevault/core/theme/app_theme.dart';
import 'package:lifevault/core/widgets/common_widgets.dart';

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

  testWidgets('DisclaimerBanner renders safety notice clearly', (tester) async {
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
    expect(find.byIcon(Icons.info_outline), findsOneWidget);
  });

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
}
