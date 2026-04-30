import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../../shared/theme/colors.dart';

// We need to define SortMode since we extracted the widgets.
enum SortMode { featured, priceLowHigh, priceHighLow, rating }

class PinnedFilterHeaderDelegate extends SliverPersistentHeaderDelegate {
  const PinnedFilterHeaderDelegate({required this.height, required this.child});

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
  bool shouldRebuild(covariant PinnedFilterHeaderDelegate oldDelegate) {
    return oldDelegate.height != height || oldDelegate.child != child;
  }
}

class HeroCustomizeCard extends StatelessWidget {
  const HeroCustomizeCard({super.key, required this.onBuildTap});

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

class BouquetProgressStrip extends StatelessWidget {
  const BouquetProgressStrip({super.key});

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
          StepPill(
            icon: Icons.filter_vintage_outlined,
            label: '1. Select',
            onTap: () => context.push('/bouquet/selection'),
          ),
          const SizedBox(width: 6),
          StepPill(
            icon: Icons.tune_outlined,
            label: '2. Config',
            onTap: () => context.push('/bouquet-builder'),
          ),
          const SizedBox(width: 6),
          StepPill(
            icon: Icons.visibility_outlined,
            label: '3. Preview',
            onTap: () => context.push('/bouquet/preview'),
          ),
        ],
      ),
    );
  }
}

class StepPill extends StatelessWidget {
  const StepPill({
    super.key,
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

class QuickCustomizationActions extends StatelessWidget {
  const QuickCustomizationActions({super.key});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        ActionChipWidget(
          label: 'Build Bouquet',
          icon: Icons.build_circle_outlined,
          onTap: () => context.push('/bouquet-builder'),
        ),
        ActionChipWidget(
          label: 'Select Flowers',
          icon: Icons.local_florist_outlined,
          onTap: () => context.push('/bouquet/selection'),
        ),
        ActionChipWidget(
          label: 'Preview & Price',
          icon: Icons.currency_exchange_outlined,
          onTap: () => context.push('/bouquet/preview'),
        ),
        ActionChipWidget(
          label: 'Saved Designs',
          icon: Icons.bookmark_border,
          onTap: () => context.push('/bouquet/saved'),
        ),
      ],
    );
  }
}

class ActionChipWidget extends StatelessWidget {
  const ActionChipWidget({
    super.key,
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

class FilterHeader extends StatelessWidget {
  const FilterHeader({
    super.key,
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
  final ValueChanged<SortMode> onSortSelected;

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
              PopupMenuButton<SortMode>(
                tooltip: 'Sort',
                onSelected: onSortSelected,
                itemBuilder: (_) => const [
                  PopupMenuItem(
                    value: SortMode.featured,
                    child: Text('Featured'),
                  ),
                  PopupMenuItem(
                    value: SortMode.priceLowHigh,
                    child: Text('Price: Low to High'),
                  ),
                  PopupMenuItem(
                    value: SortMode.priceHighLow,
                    child: Text('Price: High to Low'),
                  ),
                  PopupMenuItem(
                    value: SortMode.rating,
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
