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

enum _SortMode { featured, priceLowHigh, priceHighLow, rating }

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final _searchController = TextEditingController();
  String _query = '';
  String _selectedCategory = 'All';
  _SortMode _sortMode = _SortMode.featured;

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
      case _SortMode.featured:
        break;
      case _SortMode.priceLowHigh:
        list.sort((a, b) => a.price.compareTo(b.price));
        break;
      case _SortMode.priceHighLow:
        list.sort((a, b) => b.price.compareTo(a.price));
        break;
      case _SortMode.rating:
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
                            child: _HeroCustomizeCard(
                              onBuildTap: () =>
                                  context.push('/bouquet-builder'),
                            ),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                            child: _BouquetProgressStrip(),
                          ),
                        ),
                        SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
                            child: const _QuickCustomizationActions(),
                          ),
                        ),
                        SliverPersistentHeader(
                          pinned: true,
                          delegate: _PinnedFilterHeaderDelegate(
                            height: 140,
                            child: _FilterHeader(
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

class _PinnedFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const _PinnedFilterHeaderDelegate({
    required this.height,
    required this.child,
  });

  final double height;
  final Widget child;

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        boxShadow: overlapsContent
            ? const [
                BoxShadow(
                  color: Color(0x14000000),
                  blurRadius: 8,
                  offset: Offset(0, 4),
                ),
              ]
            : null,
      ),
      child: child,
    );
  }

  @override
  bool shouldRebuild(covariant _PinnedFilterHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class _HeroCustomizeCard extends StatelessWidget {
  const _HeroCustomizeCard({required this.onBuildTap});

  final VoidCallback onBuildTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFECE8DE), Color(0xFFD2E0D1)],
        ),
      ),
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.6),
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.local_florist, color: AppColors.sageDark),
          ),
          const SizedBox(height: 12),
          Text(
            'Create Your Own Bouquet',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Choose flowers, wrapping, and vase with live total price.',
            style: Theme.of(
              context,
            ).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          FilledButton.icon(
            onPressed: onBuildTap,
            icon: const Icon(Icons.local_florist),
            label: const Text('Start Customizing'),
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BouquetProgressStrip extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE6E3D8)),
      ),
      child: Row(
        children: [
          _StepPill(
            icon: Icons.filter_vintage_outlined,
            label: '1. Select',
            onTap: () => context.push('/bouquet/selection'),
          ),
          const SizedBox(width: 6),
          _StepPill(
            icon: Icons.tune_outlined,
            label: '2. Config',
            onTap: () => context.push('/bouquet-builder'),
          ),
          const SizedBox(width: 6),
          _StepPill(
            icon: Icons.visibility_outlined,
            label: '3. Preview',
            onTap: () => context.push('/bouquet/preview'),
          ),
        ],
      ),
    );
  }
}

class _StepPill extends StatelessWidget {
  const _StepPill({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(999),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.cream,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: const Color(0xFFE5E1D8)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16),
              const SizedBox(width: 4),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuickCustomizationActions extends StatelessWidget {
  const _QuickCustomizationActions();

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _ActionChip(
          label: 'Build Bouquet',
          icon: Icons.build_circle_outlined,
          onTap: () => context.push('/bouquet-builder'),
        ),
        _ActionChip(
          label: 'Select Flowers',
          icon: Icons.local_florist_outlined,
          onTap: () => context.push('/bouquet/selection'),
        ),
        _ActionChip(
          label: 'Preview & Price',
          icon: Icons.currency_exchange_outlined,
          onTap: () => context.push('/bouquet/preview'),
        ),
        _ActionChip(
          label: 'Saved Designs',
          icon: Icons.bookmark_border,
          onTap: () => context.push('/bouquet/saved'),
        ),
      ],
    );
  }
}

class _ActionChip extends StatelessWidget {
  const _ActionChip({
    required this.label,
    required this.icon,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(26),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(color: const Color(0xFFB8C6B5)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 18, color: AppColors.sageDark),
            const SizedBox(width: 8),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class _FilterHeader extends StatelessWidget {
  const _FilterHeader({
    required this.controller,
    required this.queryChanged,
    required this.categories,
    required this.selectedCategory,
    required this.onCategorySelected,
    required this.onSortSelected,
  });

  final TextEditingController controller;
  final ValueChanged<String> queryChanged;
  final List<String> categories;
  final String selectedCategory;
  final ValueChanged<String> onCategorySelected;
  final ValueChanged<_SortMode> onSortSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: AppColors.warmWhite,
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        children: [
          TextField(
            controller: controller,
            textInputAction: TextInputAction.search,
            onChanged: queryChanged,
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: 'Search flowers...',
              isDense: true,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFDCD8CF)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: Color(0xFFDCD8CF)),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: categories.map((c) {
                      final selected = selectedCategory == c;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(c),
                          selected: selected,
                          onSelected: (_) => onCategorySelected(c),
                          selectedColor: const Color(0xFFCFE1CC),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                            side: const BorderSide(color: Color(0xFFD8D5CC)),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              PopupMenuButton<_SortMode>(
                tooltip: 'Sort',
                onSelected: onSortSelected,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: _SortMode.featured,
                    child: Text('Featured'),
                  ),
                  PopupMenuItem(
                    value: _SortMode.priceLowHigh,
                    child: Text('Price: Low to High'),
                  ),
                  PopupMenuItem(
                    value: _SortMode.priceHighLow,
                    child: Text('Price: High to Low'),
                  ),
                  PopupMenuItem(
                    value: _SortMode.rating,
                    child: Text('Top Rated'),
                  ),
                ],
                child: Container(
                  margin: const EdgeInsets.only(left: 8),
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFD8D5CC)),
                  ),
                  child: const Icon(Icons.tune, size: 20),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
