import 'package:flutter/material.dart';

import '../../l10n/app_strings.dart';
import '../theme/app_tokens.dart';
import 'common_widgets.dart';

/// Reusable onboarding slide container (safe at 360dp width & 1.3x font scale).
class OnboardingPage extends StatelessWidget {
  const OnboardingPage({
    super.key,
    required this.title,
    this.subtitle,
    required this.child,
  });

  final String title;
  final String? subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.screenPadding,
        vertical: AppTokens.space12,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            title,
            style: theme.textTheme.headlineMedium,
            textAlign: TextAlign.center,
          ),
          if (subtitle != null) ...[
            const SizedBox(height: AppTokens.space8),
            Text(
              subtitle!,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
          const SizedBox(height: AppTokens.space24),
          child,
        ],
      ),
    );
  }
}

/// Clear DO / DON'T card used on Onboarding screen 4.
class DoDontCard extends StatelessWidget {
  const DoDontCard({
    super.key,
    required this.title,
    required this.bullets,
    required this.isDo,
  });

  final String title;
  final List<String> bullets;
  final bool isDo;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final accent = isDo ? AppTokens.careGreen : AppTokens.emergencyRed;
    final headerBg = isDo
        ? (isDark ? AppTokens.careGreenDark : AppTokens.careGreenLight)
        : (isDark
              ? AppTokens.emergencyRedContainerDark
              : AppTokens.emergencyRedContainerLight);
    final icon = isDo ? Icons.check_circle_outline : Icons.cancel_outlined;

    return InfoCard(
      padding: EdgeInsets.zero,
      borderColor: accent.withValues(alpha: 0.45),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(
              horizontal: AppTokens.cardPadding,
              vertical: AppTokens.space12,
            ),
            color: headerBg,
            child: Row(
              children: [
                Icon(icon, size: 22, color: accent),
                const SizedBox(width: AppTokens.space8),
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(AppTokens.cardPadding),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: bullets
                  .map(
                    (b) => Padding(
                      padding: const EdgeInsets.only(bottom: AppTokens.space8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            isDo ? Icons.check : Icons.close,
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: AppTokens.space8),
                          Expanded(
                            child: Text(b, style: theme.textTheme.bodyLarge),
                          ),
                        ],
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Single step row in the Home getting-started checklist.
class ChecklistTile extends StatelessWidget {
  const ChecklistTile({
    super.key,
    required this.title,
    required this.done,
    required this.onTap,
  });

  final String title;
  final bool done;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTokens.radiusSm),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: AppTokens.minTouchTarget),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 22,
                color: done
                    ? AppTokens.careGreen
                    : theme.colorScheme.onSurfaceVariant,
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: Text(
                  title,
                  style: theme.textTheme.bodyLarge?.copyWith(
                    fontWeight: FontWeight.w500,
                    decoration: done ? TextDecoration.lineThrough : null,
                    color: done
                        ? theme.colorScheme.onSurfaceVariant
                        : theme.colorScheme.onSurface,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Contextual "?" button placed in the top bar of screens.
class HelpIconButton extends StatelessWidget {
  const HelpIconButton({super.key, required this.title, required this.help});

  final String title;
  final ({String what, String add, String dont}) help;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: 'Help',
      icon: const Icon(Icons.help_outline),
      onPressed: () => showHelpSheet(context, title: title, help: help),
    );
  }
}

/// Bottom sheet displaying "What is this?", "What to add", and "Don't".
class HelpSheet extends StatelessWidget {
  const HelpSheet({super.key, required this.title, required this.help});

  final String title;
  final ({String what, String add, String dont}) help;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.screenPadding,
          AppTokens.space8,
          AppTokens.screenPadding,
          AppTokens.space24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: AppTokens.space16),
            _HelpBlock(
              icon: Icons.info_outline,
              label: 'What is this?',
              body: help.what,
            ),
            const SizedBox(height: AppTokens.space12),
            _HelpBlock(
              icon: Icons.add_circle_outline,
              label: 'What to add',
              body: help.add,
            ),
            const SizedBox(height: AppTokens.space12),
            _HelpBlock(
              icon: Icons.do_not_disturb_alt_outlined,
              label: "Don't",
              body: help.dont,
              color: AppTokens.emergencyRed,
            ),
            const SizedBox(height: AppTokens.space20),
            PrimaryButton(
              label: 'Got it',
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ),
    );
  }
}

class _HelpBlock extends StatelessWidget {
  const _HelpBlock({
    required this.icon,
    required this.label,
    required this.body,
    this.color,
  });

  final IconData icon;
  final String label;
  final String body;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = color ?? theme.colorScheme.primary;
    return InfoCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          IconBadge(
            icon: icon,
            color: c,
            backgroundColor: c.withValues(alpha: 0.12),
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: theme.textTheme.titleMedium),
                const SizedBox(height: 2),
                Text(body, style: theme.textTheme.bodyLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> showHelpSheet(
  BuildContext context, {
  required String title,
  required ({String what, String add, String dont}) help,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => HelpSheet(title: title, help: help),
  );
}

/// Short confirmation sheet shown before creating a backup.
Future<bool> showBackupPassphraseReminderSheet(BuildContext context) async {
  final ok = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppTokens.screenPadding,
          AppTokens.space8,
          AppTokens.screenPadding,
          AppTokens.space24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                const IconBadge(icon: Icons.key_outlined),
                const SizedBox(width: AppTokens.space12),
                Expanded(
                  child: Text(
                    AppStrings.backupPassphraseTitle,
                    style: Theme.of(ctx).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppTokens.space16),
            Text(
              AppStrings.backupPassphraseBody,
              style: Theme.of(ctx).textTheme.bodyLarge,
            ),
            const SizedBox(height: AppTokens.space20),
            PrimaryButton(
              label: AppStrings.backupPassphraseContinue,
              onPressed: () => Navigator.of(ctx).pop(true),
            ),
            const SizedBox(height: AppTokens.space8),
            SecondaryButton(
              label: 'Cancel',
              onPressed: () => Navigator.of(ctx).pop(false),
            ),
          ],
        ),
      ),
    ),
  );
  return ok == true;
}
