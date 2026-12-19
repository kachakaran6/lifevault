import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';
import '../../core/widgets/journey_widgets.dart';
import '../../l10n/app_strings.dart';

/// 4-screen PageView onboarding: Welcome, What you can store, Emergency Mode, Do's & Don'ts.
/// Skippable anytime; saves `onboardingCompleted` locally.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  final bool replay;

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _pageCtrl = PageController();
  int _page = 0;
  static const int _totalPages = 4;

  Future<void> _finish() async {
    final current = await ref.read(appSettingsProvider.future);
    if (!current.onboardingCompleted) {
      await ref
          .read(appSettingsProvider.notifier)
          .updateSettings(current.copyWith(onboardingCompleted: true));
    }
    if (!mounted) return;
    if (widget.replay && context.canPop()) {
      context.pop();
    } else {
      context.go('/home');
    }
  }

  void _next() {
    if (_page < _totalPages - 1) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    } else {
      _finish();
    }
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isLast = _page == _totalPages - 1;

    return Scaffold(
      appBar: AppTopBar(
        automaticallyImplyLeading: false,
        title: '',
        actions: [
          TextButton(onPressed: _finish, child: const Text(AppStrings.skip)),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: PageView(
                controller: _pageCtrl,
                onPageChanged: (i) => setState(() => _page = i),
                children: const [
                  _WelcomePage(),
                  _StoreOverviewPage(),
                  _EmergencyPreviewPage(),
                  _DoDontPage(),
                ],
              ),
            ),

            // Page indicator + Next / Get started
            Padding(
              padding: const EdgeInsets.fromLTRB(
                AppTokens.screenPadding,
                AppTokens.space8,
                AppTokens.screenPadding,
                AppTokens.space16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(_totalPages, (i) {
                      final active = i == _page;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 24 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: active
                              ? theme.colorScheme.primary
                              : theme.colorScheme.outline,
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: AppTokens.space16),
                  PrimaryButton(
                    label: isLast ? AppStrings.getStarted : AppStrings.next,
                    onPressed: _next,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WelcomePage extends StatelessWidget {
  const _WelcomePage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OnboardingPage(
      title: AppStrings.onboard1Title,
      subtitle: AppStrings.onboard1Subtitle,
      child: Column(
        children: [
          const SizedBox(height: AppTokens.space24),
          const Center(child: BrandLogo(size: 112)),
          const SizedBox(height: AppTokens.space24),
          InfoCard(
            child: Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 24,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    'No account or login needed. Everything stays on this phone.',
                    style: theme.textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _StoreOverviewPage extends StatelessWidget {
  const _StoreOverviewPage();

  static const _icons = [
    Icons.family_restroom_outlined,
    Icons.folder_outlined,
    Icons.contact_phone_outlined,
    Icons.medical_services_outlined,
    Icons.local_hospital_outlined,
    Icons.health_and_safety_outlined,
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OnboardingPage(
      title: AppStrings.onboard2Title,
      subtitle: AppStrings.onboard2Subtitle,
      child: Column(
        children: List.generate(AppStrings.onboard2Items.length, (i) {
          final item = AppStrings.onboard2Items[i];
          return Padding(
            padding: const EdgeInsets.only(bottom: AppTokens.cardGap),
            child: InfoCard(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.cardPadding,
                vertical: AppTokens.space12,
              ),
              child: Row(
                children: [
                  Icon(_icons[i], size: 24, color: theme.colorScheme.primary),
                  const SizedBox(width: AppTokens.space12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.title, style: theme.textTheme.titleMedium),
                        Text(item.desc, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        }),
      ),
    );
  }
}

class _EmergencyPreviewPage extends StatelessWidget {
  const _EmergencyPreviewPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return OnboardingPage(
      title: AppStrings.onboard3Title,
      subtitle: AppStrings.onboard3Subtitle,
      child: InfoCard(
        borderColor: AppTokens.emergencyRed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.space12,
                vertical: AppTokens.space8,
              ),
              decoration: BoxDecoration(
                color: AppTokens.emergencyRed,
                borderRadius: BorderRadius.circular(AppTokens.radiusSm),
              ),
              child: const Text(
                'EMERGENCY MODE PREVIEW',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: AppTokens.space12),
            Text('Asha Patel', style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.space8),
            const _PreviewRow(label: 'Blood group', value: 'O+'),
            const _PreviewRow(label: 'Allergies', value: 'Penicillin (Severe)'),
            const _PreviewRow(label: 'Medicines', value: 'Metformin 500 mg'),
            const _PreviewRow(label: 'Emergency contact', value: 'Call Vikram'),
          ],
        ),
      ),
    );
  }
}

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label, style: theme.textTheme.labelSmall)),
          Text(
            value,
            style: theme.textTheme.bodyLarge?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _DoDontPage extends StatelessWidget {
  const _DoDontPage();

  @override
  Widget build(BuildContext context) {
    return OnboardingPage(
      title: AppStrings.onboard4Title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: const [
          DoDontCard(
            title: AppStrings.doTitle,
            bullets: AppStrings.doBullets,
            isDo: true,
          ),
          SizedBox(height: AppTokens.cardGap),
          DoDontCard(
            title: AppStrings.dontTitle,
            bullets: AppStrings.dontBullets,
            isDo: false,
          ),
        ],
      ),
    );
  }
}
