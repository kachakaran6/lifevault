import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../config/app_config.dart';
import '../theme/app_tokens.dart';
import '../utils/formatters.dart';

/// Offline BrandKit SVG logo widget.
class BrandLogo extends StatelessWidget {
  const BrandLogo({
    super.key,
    this.horizontal = false,
    this.reversed = false,
    this.size = 40,
  });

  final bool horizontal;
  final bool reversed;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = horizontal
        ? (reversed
              ? 'assets/brand/lifevault-reversed-white.svg'
              : 'assets/brand/lifevault-primary-horizontal.svg')
        : 'assets/brand/lifevault-icon-primary.svg';

    return SvgPicture.asset(
      asset,
      height: size,
      semanticsLabel: AppConfig.appName,
    );
  }
}

/// Consistent bordered surface card aligned with BrandKit design rules.
class SectionCard extends StatelessWidget {
  const SectionCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(AppTokens.cardPadding),
    this.borderColor,
    this.backgroundColor,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? borderColor;
  final Color? backgroundColor;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final border = borderColor ?? theme.colorScheme.outline;
    final bg = backgroundColor ?? theme.colorScheme.surface;

    final content = Padding(padding: padding, child: child);
    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
        side: BorderSide(color: border, width: borderColor != null ? 1.5 : 1),
      ),
      clipBehavior: Clip.antiAlias,
      child: onTap != null ? InkWell(onTap: onTap, child: content) : content,
    );
  }
}

/// Status chip that ALWAYS pairs an icon with readable text (never color alone).
class StatusChip extends StatelessWidget {
  const StatusChip({
    super.key,
    required this.label,
    required this.icon,
    this.backgroundColor,
    this.foregroundColor,
    this.borderColor,
  });

  final String label;
  final IconData icon;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? scheme.surfaceContainer;
    final fg = foregroundColor ?? scheme.onSurface;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppTokens.space8,
        vertical: AppTokens.space4,
      ),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(AppTokens.radiusSm),
        border: Border.all(
          color: borderColor ?? fg.withValues(alpha: 0.25),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: fg),
          const SizedBox(width: AppTokens.space4),
          Flexible(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: fg,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Prominent loading view.
class LoadingStateView extends StatelessWidget {
  const LoadingStateView({super.key, this.message = 'Loading local data...'});
  final String message;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: AppTokens.space16),
            Text(message, style: Theme.of(context).textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// Accessible empty state with clear next action.
class EmptyStateView extends StatelessWidget {
  const EmptyStateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: AppTokens.space16),
            Text(
              title,
              style: theme.textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: AppTokens.space8),
            Text(
              message,
              style: theme.textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: AppTokens.space20),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Accessible error state with recovery option.
class ErrorStateView extends StatelessWidget {
  const ErrorStateView({
    super.key,
    required this.message,
    this.recoveryHint,
    this.onRetry,
  });

  final String message;
  final String? recoveryHint;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppTokens.space24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.error_outline, size: 48, color: theme.colorScheme.error),
            const SizedBox(height: AppTokens.space16),
            Text(
              message,
              style: theme.textTheme.titleMedium,
              textAlign: TextAlign.center,
            ),
            if (recoveryHint != null) ...[
              const SizedBox(height: AppTokens.space8),
              Text(
                recoveryHint!,
                style: theme.textTheme.bodyMedium,
                textAlign: TextAlign.center,
              ),
            ],
            if (onRetry != null) ...[
              const SizedBox(height: AppTokens.space20),
              OutlinedButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Medical safety & non-verification disclaimer banner.
class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({
    super.key,
    this.text = AppConfig.medicalDisclaimer,
    this.compact = false,
  });

  final String text;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = scheme.brightness == Brightness.dark;
    return Container(
      padding: EdgeInsets.all(compact ? AppTokens.space12 : AppTokens.space16),
      decoration: BoxDecoration(
        color: isDark
            ? AppTokens.warningAmberContainerDark
            : AppTokens.warningAmberContainerLight,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        border: Border.all(
          color: AppTokens.warningAmber.withValues(alpha: 0.4),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.info_outline,
            size: 20,
            color: isDark ? const Color(0xFFFCD34D) : AppTokens.warningAmber,
          ),
          const SizedBox(width: AppTokens.space12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: compact ? 12 : 13,
                height: 1.4,
                color: isDark
                    ? const Color(0xFFFEF3C7)
                    : const Color(0xFF78350F),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Displays sensitive identifier masked by default with deliberate reveal toggle.
class MaskedTextRow extends StatefulWidget {
  const MaskedTextRow({super.key, required this.label, required this.value});

  final String label;
  final String? value;

  @override
  State<MaskedTextRow> createState() => _MaskedTextRowState();
}

class _MaskedTextRowState extends State<MaskedTextRow> {
  bool _revealed = false;

  @override
  Widget build(BuildContext context) {
    final hasValue = widget.value != null && widget.value!.trim().isNotEmpty;
    final shown = !hasValue
        ? 'Not provided'
        : (_revealed
              ? widget.value!.trim()
              : AppFormatters.maskSensitiveNumber(widget.value));

    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.label, style: Theme.of(context).textTheme.labelSmall),
              const SizedBox(height: 2),
              Text(
                shown,
                style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ),
        if (hasValue)
          TextButton.icon(
            onPressed: () => setState(() => _revealed = !_revealed),
            icon: Icon(
              _revealed
                  ? Icons.visibility_off_outlined
                  : Icons.visibility_outlined,
              size: 18,
            ),
            label: Text(_revealed ? 'Hide' : 'Reveal'),
          ),
      ],
    );
  }
}

/// Standard confirmation dialog for destructive actions (delete profile, delete all).
Future<bool> showConfirmDestructiveDialog(
  BuildContext context, {
  required String title,
  required String message,
  String confirmLabel = 'Delete permanently',
  String cancelLabel = 'Cancel',
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: AppTokens.emergencyRed,
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return result == true;
}
