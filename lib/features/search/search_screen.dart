import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Offline search with pill input, category filter chips, and icon-badged results.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryCtrl = TextEditingController();
  List<SearchHit> _hits = [];
  SearchHitType? _filterType;
  bool _searching = false;

  Future<void> _runSearch(String q) async {
    if (q.trim().isEmpty) {
      setState(() {
        _hits = [];
        _searching = false;
      });
      return;
    }
    setState(() => _searching = true);
    final results = await ref.read(repositoryProvider).searchAll(q);
    if (!mounted) return;
    setState(() {
      _hits = results;
      _searching = false;
    });
  }

  IconData _iconFor(SearchHitType t) => switch (t) {
    SearchHitType.person => Icons.person_outline,
    SearchHitType.document => Icons.description_outlined,
    SearchHitType.doctor => Icons.medical_services_outlined,
    SearchHitType.hospital => Icons.local_hospital_outlined,
    SearchHitType.contact => Icons.contact_phone_outlined,
  };

  void _openHit(SearchHit hit) {
    switch (hit.type) {
      case SearchHitType.person:
        context.push('/profiles/${hit.id}');
      case SearchHitType.document:
        context.push(
          hit.personId != null
              ? '/documents?personId=${hit.personId}'
              : '/documents',
        );
      case SearchHitType.doctor:
        context.push('/doctors');
      case SearchHitType.hospital:
        context.push('/hospitals');
      case SearchHitType.contact:
        context.push('/contacts');
    }
  }

  @override
  void dispose() {
    _queryCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final filtered = _filterType == null
        ? _hits
        : _hits.where((h) => h.type == _filterType).toList();

    return Scaffold(
      appBar: const AppTopBar(title: 'Search'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppTokens.screenPadding,
              AppTokens.space16,
              AppTokens.screenPadding,
              AppTokens.space8,
            ),
            child: TextField(
              controller: _queryCtrl,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'Search people, docs, doctors, hospitals...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _queryCtrl.text.isNotEmpty
                    ? IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _queryCtrl.clear();
                          _runSearch('');
                        },
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                  borderSide: BorderSide(color: theme.colorScheme.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppTokens.radiusXl),
                  borderSide: BorderSide(
                    color: theme.colorScheme.primary,
                    width: 2,
                  ),
                ),
              ),
              onChanged: _runSearch,
            ),
          ),
          if (_hits.isNotEmpty)
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.fromLTRB(
                AppTokens.screenPadding,
                AppTokens.space4,
                AppTokens.screenPadding,
                AppTokens.space8,
              ),
              child: Row(
                children: [
                  AppFilterChip(
                    label: 'All (${_hits.length})',
                    selected: _filterType == null,
                    onSelected: () => setState(() => _filterType = null),
                  ),
                  const SizedBox(width: AppTokens.space8),
                  ...SearchHitType.values.map((t) {
                    final count = _hits.where((h) => h.type == t).length;
                    if (count == 0) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(right: AppTokens.space8),
                      child: AppFilterChip(
                        label: '${t.label} ($count)',
                        selected: _filterType == t,
                        onSelected: () => setState(
                          () => _filterType = _filterType == t ? null : t,
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          Expanded(
            child: _searching
                ? const LoadingStateView(message: 'Searching...')
                : _queryCtrl.text.trim().isEmpty
                ? const EmptyState(
                    icon: Icons.search,
                    title: 'Search everything offline',
                    message:
                        'Find people, allergies, medicines, documents, doctors, hospitals, or contacts.',
                  )
                : filtered.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off,
                    title: 'No matches found',
                    message: 'Try another keyword or clear the filter.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.screenPadding,
                      vertical: AppTokens.space8,
                    ),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppTokens.cardGap),
                    itemBuilder: (ctx, i) {
                      final h = filtered[i];
                      return ListCard(
                        onTap: () => _openHit(h),
                        child: Row(
                          children: [
                            IconBadge(icon: _iconFor(h.type)),
                            const SizedBox(width: AppTokens.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    h.title,
                                    style: theme.textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${h.type.label} · ${h.subtitle}',
                                    style: theme.textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
