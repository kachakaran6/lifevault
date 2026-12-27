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
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  void _back() {
    if (_page > 0) {
      _pageCtrl.previousPage(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
      );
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
        showBottomBorder: false,
        title: '',
        titleWidget: _page > 0
            ? IconButton(
                tooltip: 'Back',
                icon: const Icon(Icons.arrow_back),
                onPressed: _back,
              )
            : null,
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

            // Animated page indicator + Next / Get started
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
                      return AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        curve: Curves.easeOut,
                        margin: const EdgeInsets.symmetric(horizontal: 4),
                        width: active ? 26 : 8,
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
          const SizedBox(height: AppTokens.space12),
          Container(
            width: 136,
            height: 136,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
              border: Border.all(
                color: theme.colorScheme.primary.withValues(alpha: 0.2),
                width: 2,
              ),
            ),
            child: const BrandLogo(size: 82),
          ),
          const SizedBox(height: AppTokens.space24),
          InfoCard(
            child: Column(
              children: const [
                _TrustRow(
                  icon: Icons.wifi_off_outlined,
                  title: '100% Offline',
                  subtitle: 'Works in basements, ambulances, and remote areas.',
                ),
                Divider(),
                _TrustRow(
                  icon: Icons.lock_outline,
                  title: 'Encrypted on device',
                  subtitle: 'Protected locally with AES-256 encryption.',
                ),
                Divider(),
                _TrustRow(
                  icon: Icons.person_off_outlined,
                  title: 'No account needed',
                  subtitle: 'Zero sign-up, zero cloud servers, zero tracking.',
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TrustRow extends StatelessWidget {
  const _TrustRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
      child: Row(
        children: [
          IconBadge(icon: icon, size: 38, iconSize: 20),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(subtitle, style: theme.textTheme.labelSmall),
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
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: AppTokens.cardGap,
          crossAxisSpacing: AppTokens.cardGap,
          childAspectRatio: 1.08,
        ),
        itemCount: AppStrings.onboard2Items.length,
        itemBuilder: (ctx, i) {
          final item = AppStrings.onboard2Items[i];
          return InfoCard(
            padding: const EdgeInsets.all(AppTokens.space12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconBadge(icon: _icons[i], size: 38, iconSize: 20),
                const Spacer(),
                Text(
                  item.title,
                  style: theme.textTheme.titleMedium,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  item.desc,
                  style: theme.textTheme.labelSmall,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _EmergencyPreviewPage extends StatelessWidget {
  const _EmergencyPreviewPage();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final alertBg = isDark
        ? AppTokens.emergencyRedContainerDark
        : AppTokens.emergencyRedContainerLight;

    return OnboardingPage(
      title: AppStrings.onboard3Title,
      subtitle: AppStrings.onboard3Subtitle,
      child: InfoCard(
        padding: EdgeInsets.zero,
        borderColor: AppTokens.emergencyRed,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: AppTokens.cardPadding,
                vertical: AppTokens.space12,
              ),
              color: AppTokens.emergencyRed,
              child: const Row(
                children: [
                  Icon(Icons.emergency_outlined, color: Colors.white, size: 20),
                  SizedBox(width: AppTokens.space8),
                  Text(
                    'EMERGENCY MODE PREVIEW',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(AppTokens.cardPadding),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Asha Patel',
                              style: theme.textTheme.titleLarge,
                            ),
                            Text(
                              'Age 54 · Female',
                              style: theme.textTheme.labelSmall,
                            ),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppTokens.space12,
                          vertical: AppTokens.space8,
                        ),
                        decoration: BoxDecoration(
                          color: alertBg,
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                          border: Border.all(
                            color: AppTokens.emergencyRed,
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          'O+',
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: AppTokens.emergencyRed,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: AppTokens.space12),
                  Container(
                    padding: const EdgeInsets.all(AppTokens.space12),
                    decoration: BoxDecoration(
                      color: alertBg,
                      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.warning_amber_rounded,
                          color: AppTokens.emergencyRed,
                          size: 20,
                        ),
                        const SizedBox(width: AppTokens.space8),
                        Expanded(
                          child: Text(
                            'Allergy: Penicillin (Severe)',
                            style: theme.textTheme.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppTokens.space12),
                  const _PreviewRow(
                    label: 'Medicines',
                    value: 'Metformin 500 mg',
                  ),
                  const Divider(),
                  const _PreviewRow(
                    label: 'Emergency contact',
                    value: 'Vikram Patel (Son)',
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

class _PreviewRow extends StatelessWidget {
  const _PreviewRow({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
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
