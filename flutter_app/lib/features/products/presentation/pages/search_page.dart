import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import '../providers/product_provider.dart';
import '../widgets/product_card.dart';

final _searchQueryProvider = StateProvider<String>((ref) => '');
final _sortByProvider = StateProvider<String>((ref) => 'name_asc');
final _availableOnlyProvider = StateProvider<bool>((ref) => false);

final searchResultsProvider = FutureProvider<List<ProductModel>>((ref) async {
  final q = ref.watch(_searchQueryProvider);
  final sortBy = ref.watch(_sortByProvider);
  final availableOnly = ref.watch(_availableOnlyProvider);
  if (q.length < 2) return [];
  final repo = ref.watch(productRepositoryProvider);
  return repo.search(q, sortBy: sortBy, availableOnly: availableOnly);
});

class SearchPage extends ConsumerStatefulWidget {
  const SearchPage({super.key});

  @override
  ConsumerState<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends ConsumerState<SearchPage> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final async = ref.watch(searchResultsProvider);
    final sortBy = ref.watch(_sortByProvider);
    final availableOnly = ref.watch(_availableOnlyProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _controller,
              decoration: const InputDecoration(
                hintText: 'Search flowers...',
                prefixIcon: Icon(Icons.search),
              ),
              onChanged: (v) =>
                  ref.read(_searchQueryProvider.notifier).state = v,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: sortBy,
                    decoration: const InputDecoration(
                      labelText: 'Sort',
                      isDense: true,
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'name_asc',
                        child: Text('Name A-Z'),
                      ),
                      DropdownMenuItem(value: 'newest', child: Text('Newest')),
                      DropdownMenuItem(
                        value: 'price_asc',
                        child: Text('Price Low-High'),
                      ),
                      DropdownMenuItem(
                        value: 'price_desc',
                        child: Text('Price High-Low'),
                      ),
                      DropdownMenuItem(
                        value: 'rating_desc',
                        child: Text('Top Rated'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        ref.read(_sortByProvider.notifier).state = v;
                      }
                    },
                  ),
                ),
                const SizedBox(width: 12),
                FilterChip(
                  label: const Text('In stock'),
                  selected: availableOnly,
                  onSelected: (v) =>
                      ref.read(_availableOnlyProvider.notifier).state = v,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Expanded(
            child: async.when(
              data: (list) {
                if (_controller.text.length < 2) {
                  return const Center(
                    child: Text('Type at least 2 characters'),
                  );
                }
                if (list.isEmpty) {
                  return const Center(child: Text('No results'));
                }
                return ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final p = list[i];
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ProductCard(
                        id: p.id,
                        name: p.name,
                        priceLabel: formatMoney(p.price),
                        imageUrl: p.imageUrls.isNotEmpty
                            ? p.imageUrls.first
                            : null,
                        onTap: () => context.push('/product/${p.id}'),
                      ),
                    );
                  },
                );
              },
              loading: () => const Center(child: CircularProgressIndicator()),
              error: (e, _) => Center(child: Text(e.toString())),
            ),
          ),
        ],
      ),
    );
  }
}
