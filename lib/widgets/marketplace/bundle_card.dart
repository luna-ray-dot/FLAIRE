import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../models/marketplace/bundle_discount.dart';

class BundleCard extends StatelessWidget {
  final BundleDiscount bundle;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final bool showAddToCart;

  const BundleCard({
    super.key,
    required this.bundle,
    this.onTap,
    this.onAddToCart,
    this.showAddToCart = true,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final totalValue = bundle.originalTotalLP.toDouble();
    final bundlePrice = bundle.bundlePriceLP.toDouble();

    return Card(
      elevation: 2,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Stack(
              children: [
                AspectRatio(
                  aspectRatio: 4 / 3,
                  child: bundle.imageUrl != null && bundle.imageUrl!.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: bundle.imageUrl!,
                          fit: BoxFit.cover,
                          placeholder: (context, url) =>
                              Container(color: theme.colorScheme.surfaceVariant),
                          errorWidget: (context, url, error) =>
                              Container(color: theme.colorScheme.surfaceVariant),
                        )
                      : Container(color: theme.colorScheme.surfaceVariant),
                ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.red,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'SAVE ${bundle.savingsPercent.toStringAsFixed(0)}%',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(bundle.title,
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.bold),
                      maxLines: 2),
                  SizedBox(height: 8),
                  Text('${bundle.itemIds.length} items',
                      style: theme.textTheme.bodySmall),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Text('${totalValue.toStringAsFixed(0)} LP',
                          style: TextStyle(
                              decoration: TextDecoration.lineThrough)),
                      SizedBox(width: 8),
                      Text('${bundlePrice.toStringAsFixed(0)} LP',
                          style: theme.textTheme.titleLarge?.copyWith(
                              color: theme.colorScheme.primary,
                              fontWeight: FontWeight.bold)),
                    ],
                  ),
                  if (showAddToCart && onAddToCart != null) ...[
                    SizedBox(height: 12),
                    SizedBox(
                        width: double.infinity,
                        child: ElevatedButton(
                            onPressed: onAddToCart,
                            child: Text('Add to Cart'))),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
