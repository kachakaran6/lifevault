import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/providers.dart';
import '../../core/theme/app_tokens.dart';
import '../../core/widgets/common_widgets.dart';
import '../../domain/entities/entities.dart';

/// Offline search using shared AppTopBar, ListCard, and EmptyState.
class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _queryCtrl = TextEditingController();
  List<SearchHit> _hits = [];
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
    return Scaffold(
      appBar: const AppTopBar(title: 'Search'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(AppTokens.screenPadding),
            child: TextField(
              controller: _queryCtrl,
              autofocus: true,
              decoration: InputDecoration(
                labelText: 'Search offline',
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
              ),
              onChanged: _runSearch,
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
                        'Find people, documents, doctors, hospitals, or contacts.',
                  )
                : _hits.isEmpty
                ? const EmptyState(
                    icon: Icons.search_off,
                    title: 'No matches found',
                    message: 'Try another word.',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppTokens.screenPadding,
                      vertical: AppTokens.space8,
                    ),
                    itemCount: _hits.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(height: AppTokens.cardGap),
                    itemBuilder: (ctx, i) {
                      final h = _hits[i];
                      return ListCard(
                        onTap: () => _openHit(h),
                        child: Row(
                          children: [
                            Icon(
                              _iconFor(h.type),
                              size: 24,
                              color: Theme.of(context).colorScheme.primary,
                            ),
                            const SizedBox(width: AppTokens.space12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    h.title,
                                    style: Theme.of(
                                      context,
                                    ).textTheme.titleMedium,
                                  ),
                                  Text(
                                    '${h.type.label} · ${h.subtitle}',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                ],
                              ),
                            ),
                            const Icon(Icons.chevron_right),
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
