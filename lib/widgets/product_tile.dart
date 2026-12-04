import 'package:flutter/material.dart';

import '../core/constants/app_sizes.dart';

import 'product_image.dart';
import 'status_badge.dart';

class ProductTile extends StatelessWidget {
  const ProductTile({
    super.key,
    required this.image,
    required this.name,
    required this.quantity,
    required this.status,
    this.onTap,
    this.onUpdateStock,
    this.onDeleteStock,
    this.onRecordSale,
  });
  final String image;
  final String name;
  final String quantity;
  final String status;
  final VoidCallback? onTap;
  final VoidCallback? onUpdateStock;
  final VoidCallback? onDeleteStock;
  final VoidCallback? onRecordSale;

  void _selectAction(String action) {
    if (action == 'update') onUpdateStock?.call();
    if (action == 'delete') onDeleteStock?.call();
    if (action == 'sale') onRecordSale?.call();
  }

  List<PopupMenuEntry<String>> _menuItems() => [
    if (onRecordSale != null)
      const PopupMenuItem(value: 'sale', child: Text('Record Sale')),
    if (onUpdateStock != null)
      const PopupMenuItem(value: 'update', child: Text('Update Stock')),
    if (onDeleteStock != null)
      const PopupMenuItem(value: 'delete', child: Text('Delete Stock')),
  ];

  Future<void> _showLongPressMenu(BuildContext context) async {
    if (onRecordSale == null &&
        onUpdateStock == null &&
        onDeleteStock == null) {
      return;
    }
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return;
    final topLeft = box.localToGlobal(Offset.zero);
    final bottomRight = box.localToGlobal(box.size.bottomRight(Offset.zero));
    final action = await showMenu<String>(
      context: context,
      position: RelativeRect.fromLTRB(
        topLeft.dx,
        topLeft.dy,
        bottomRight.dx,
        bottomRight.dy,
      ),
      items: _menuItems(),
    );
    if (action != null) _selectAction(action);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: AppSizes.sm),
    child: Material(
      color: Theme.of(context).colorScheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        onLongPress: () => _showLongPressMenu(context),
        child: Padding(
          padding: AppSizes.tilePadding,
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: ColoredBox(
                  color: Theme.of(context).colorScheme.surface,
                  child: ProductImage(
                    url: image,
                    width: 54,
                    height: 58,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(width: AppSizes.spacing12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: AppSizes.xs),
                    Text(
                      'Qty: $quantity',
                      style: TextStyle(
                        fontSize: 11,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (onUpdateStock != null || onDeleteStock != null) ...[
                      const SizedBox(height: AppSizes.sm),
                      StatusBadge(status: status),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: AppSizes.sm),
              if (onUpdateStock == null && onDeleteStock == null)
                StatusBadge(status: status),
            ],
          ),
        ),
      ),
    ),
  );
}
