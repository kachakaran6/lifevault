import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/providers.dart';
import '../../core/ecosystem/samyukt_registry_service.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';

/// "Our Apps" catalog screen backed exclusively by the Samyukt GitHub JSON registry.
class OurAppsScreen extends ConsumerWidget {
  const OurAppsScreen({super.key});

  Future<void> _openListing(BuildContext context, SamyuktAppEntry app) async {
    final url = app.playStoreUrl;
    if (url == null) return;
    try {
      await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Play Store listing.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final registryAsync = ref.watch(ourAppsProvider);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppTopBar(
        title: 'Our Apps',
        actions: [
          IconButton(
            tooltip: 'Refresh',
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(ourAppsProvider),
          ),
        ],
      ),
      body: registryAsync.when(
        loading: () => const LoadingStateView(message: 'Loading Our Apps...'),
        error: (_, _) => ErrorStateView(
          message: 'Could not load Our Apps.',
          onRetry: () => ref.invalidate(ourAppsProvider),
        ),
        data: (result) {
          if (result.hasError && result.apps.isEmpty) {
            return ErrorStateView(
              message: 'Unable to load the Samyukt apps catalog offline.',
              recoveryHint: 'Connect to the internet and try again.',
              onRetry: () => ref.invalidate(ourAppsProvider),
            );
          }

          if (result.apps.isEmpty) {
            return const EmptyState(
              icon: Icons.apps_outlined,
              title: 'No apps available',
              message: 'Check back later for Samyukt apps.',
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppTokens.screenPadding),
            itemCount: result.apps.length + (result.fromCache ? 1 : 0),
            separatorBuilder: (_, _) =>
                const SizedBox(height: AppTokens.cardGap),
            itemBuilder: (ctx, idx) {
              if (result.fromCache && idx == 0) {
                return Text(
                  'Showing cached catalog (offline)',
                  style: theme.textTheme.labelSmall,
                );
              }
              final app = result.apps[result.fromCache ? idx - 1 : idx];
              return ListCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(
                            AppTokens.radiusSm,
                          ),
                          child: app.iconUrl != null
                              ? Image.network(
                                  app.iconUrl!,
                                  width: 52,
                                  height: 52,
                                  fit: BoxFit.cover,
                                  errorBuilder: (_, _, _) => _FallbackAppIcon(),
                                )
                              : _FallbackAppIcon(),
                        ),
                        const SizedBox(width: AppTokens.space12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                app.appName,
                                style: theme.textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              StatusChip(
                                icon: app.status.isLiveOnStore
                                    ? Icons.check_circle_outline
                                    : Icons.schedule_outlined,
                                label: app.status.label,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (app.description.isNotEmpty) ...[
                      const SizedBox(height: AppTokens.space12),
                      Text(app.description, style: theme.textTheme.bodyLarge),
                    ],
                    if (app.status.isLiveOnStore &&
                        app.playStoreUrl != null) ...[
                      const SizedBox(height: AppTokens.space12),
                      SecondaryButton(
                        label: 'View App',
                        icon: Icons.open_in_new,
                        height: AppTokens.minTouchTarget,
                        onPressed: () => _openListing(context, app),
                      ),
                    ],
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _FallbackAppIcon extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: 52,
      height: 52,
      color: scheme.primaryContainer,
      alignment: Alignment.center,
      child: Icon(Icons.apps_outlined, color: scheme.onPrimaryContainer),
    );
  }
}
