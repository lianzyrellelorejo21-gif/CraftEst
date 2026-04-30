import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/utils/formatters.dart';
import '../../../../shared/theme/colors.dart';
import '../../../../shared/widgets/error_widget.dart';
import '../../../../shared/widgets/loading_widget.dart';
import '../../data/models/product_model.dart';
import '../providers/product_provider.dart';
import '../widgets/product_card.dart';
import '../widgets/home_widgets.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  SortMode _sortMode = SortMode.featured;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<ProductModel> _applyFilters(List<ProductModel> input) {
    var list = input.where((p) {
      final matchesQuery =
          _query.isEmpty ||
          p.name.toLowerCase().contains(_query.toLowerCase()) ||
          (p.description ?? '').toLowerCase().contains(_query.toLowerCase());
      final matchesCategory =
          _selectedCategory == 'All' ||
          (p.categoryName ?? 'Uncategorized') == _selectedCategory;
      return matchesQuery && matchesCategory;
    }).toList();

    switch (_sortMode) {
      case SortMode.featured:
        break;
      case SortMode.priceLowHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case SortMode.priceHighLow:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case SortMode.rating:
        list.sort((a, b) => b.rating.compareTo(a.rating));
        break;
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final asyncProducts = ref.watch(productsProvider);
    return Scaffold(
      backgroundColor: AppColors.warmWhite,
      appBar: AppBar(
        backgroundColor: AppColors.warmWhite,
        title: const Text('CraftEst'),
        centerTitle: true,
      ),
      body: asyncProducts.when(
        loading: () => const LoadingWidget(),
        error: (e, _) => AppErrorWidget(
          message: e.toString(),
          onRetry: () => ref.invalidate(productsProvider),
        ),
        data: (products) {
          final categories = <String>{
            'All',
            ...products.map((p) => p.categoryName ?? 'Uncategorized'),
          }.toList();
          final filtered = _applyFilters(products);

          return RefreshIndicator(
            onRefresh: () async => ref.invalidate(productsProvider),
            child: LayoutBuilder(
              builder: (context, constraints) {
                const maxContentWidth = 460.0;
                final itemWidth = (maxContentWidth - 16 - 16 - 12) / 2;
                final itemHeight = itemWidth / 0.66;

                return Align(
                  alignment: Alignment.topCenter,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(
                      maxWidth: maxContentWidth,
                    ),
                    child: CustomScrollView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      slivers: [
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
                            child: HeroCustomizeCard(
                              onBuildTap: () =>
                                  context.push('/bouquet-builder'),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: const BouquetProgressStrip(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: const QuickCustomizationActions(),
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: PinnedFilterHeaderDelegate(
                            height: 140,
                            child: FilterHeader(
                              controller: _searchController,
                              queryChanged: (v) =>
                                  setState(() => _query = v.trim()),
                              categories: categories,
                              selectedCategory: _selectedCategory,
                              onCategorySelected: (c) =>
                                  setState(() => _selectedCategory = c),
                              onSortSelected: (mode) =>
                                  setState(() => _sortMode = mode),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Flowers',
                                  style: Theme.of(context).textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.cream,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    '${filtered.length} items',
                                    style: Theme.of(context)
                                        .textTheme
                                        .labelMedium
                                        ?.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (filtered.isEmpty)
                          const SliverToBoxAdapter(
                            child: Padding(
                              padding: EdgeInsets.fromLTRB(16, 20, 16, 30),
                              child: Center(
                                child: Text('No products match your filters.'),
                              ),
                            ),
                          )
                        else
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                            sliver: SliverGrid(
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 2,
                                    mainAxisSpacing: 12,
                                    crossAxisSpacing: 12,
                                    childAspectRatio: itemWidth / itemHeight,
                                  ),
                              delegate: SliverChildBuilderDelegate((
                                context,
                                i,
                              ) {
                                final p = filtered[i];
                                return ProductCard(
                                  id: p.id,
                                  name: p.name,
                                  categoryLabel: p.categoryName,
                                  priceLabel: formatMoney(p.price),
                                  imageUrl: p.imageUrls.isNotEmpty
                                      ? p.imageUrls.first
                                      : null,
                                  onTap: () => context.push('/product/${p.id}'),
                                );
                              }, childCount: filtered.length),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
