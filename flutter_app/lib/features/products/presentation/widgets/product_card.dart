import 'package:flutter/material.dart';
import '../../../../shared/theme/colors.dart';

class ProductCard extends StatelessWidget {
  const ProductCard({
    super.key,
    required this.id,
    required this.name,
    required this.priceLabel,
    this.imageUrl,
    this.categoryLabel,
    required this.onTap,
  });
  final String id;
  final String name;
  final String priceLabel;
  final String? imageUrl;
  final String? categoryLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: Color(0xFFE5E1D8)),
      ),
      child: InkWell(
        onTap: onTap,
        child: LayoutBuilder(
          builder: (context, c) {
            final isCompact = c.maxWidth < 170;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Hero(
                    tag:
                        'product-image-$name', // Better to use ID, but name works for now
                    child: imageUrl != null
                        ? Image.network(
                            imageUrl!,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stack) =>
                                _placeholder(),
                          )
                        : _placeholder(),
                  ),
                ),
                Padding(
                  padding: EdgeInsets.all(isCompact ? 8 : 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (categoryLabel != null && categoryLabel!.isNotEmpty)
                        Container(
                          margin: const EdgeInsets.only(bottom: 6),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.cream,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            categoryLabel!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.labelSmall
                                ?.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      Text(
                        name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style:
                            (isCompact
                                    ? Theme.of(context).textTheme.bodyMedium
                                    : Theme.of(context).textTheme.titleSmall)
                                ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(
                            priceLabel,
                            style:
                                (isCompact
                                        ? Theme.of(context).textTheme.bodyMedium
                                        : Theme.of(
                                            context,
                                          ).textTheme.labelLarge)
                                    ?.copyWith(
                                      fontWeight: FontWeight.w700,
                                      color: AppColors.sageDark,
                                    ),
                          ),
                          const Spacer(),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: isCompact ? 16 : 18,
                            color: AppColors.sageDark,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _placeholder() => Container(
    color: const Color(0xFFEDEBE4),
    child: const Icon(Icons.local_florist, size: 46, color: AppColors.sage),
  );
}
