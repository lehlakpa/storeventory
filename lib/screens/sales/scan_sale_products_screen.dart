import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../blocs/inventory_cubit.dart';
import '../../core/constants/app_sizes.dart';
import '../../models/product_ui_model.dart';

class ScanSaleProductsScreen extends StatefulWidget {
  const ScanSaleProductsScreen({super.key});
  @override
  State<ScanSaleProductsScreen> createState() => _ScanSaleProductsScreenState();
}

class _ScanSaleProductsScreenState extends State<ScanSaleProductsScreen> {
  final MobileScannerController _controller = MobileScannerController(
    detectionSpeed: DetectionSpeed.noDuplicates,
  );
  final Map<String, int> _cart = {};
  String? _lastCode;
  DateTime _lastScanAt = DateTime.fromMillisecondsSinceEpoch(0);

  void _onDetect(BarcodeCapture capture) {
    for (final barcode in capture.barcodes) {
      final code = barcode.rawValue?.trim();
      if (code == null || code.isEmpty) continue;
      final now = DateTime.now();
      if (code == _lastCode &&
          now.difference(_lastScanAt).inMilliseconds < 900) {
        return;
      }
      _lastCode = code;
      _lastScanAt = now;
      _addBarcode(code);
      return;
    }
  }

  void _addBarcode(String code) {
    final product = context.read<InventoryCubit>().productByBarcode(code);
    if (product == null) {
      _notify('No product matches this barcode.');
      return;
    }
    final count = _cart[product.id] ?? 0;
    if (product.quantity <= 0 || count >= product.quantity) {
      _notify('${product.name} has no more stock available.');
      return;
    }
    setState(() => _cart[product.id] = count + 1);
    _notify('${product.name} added to bill.');
  }

  void _notify(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: const Duration(milliseconds: 900),
        ),
      );
  }

  void _changeQuantity(ProductUiModel product, int delta) {
    final next = (_cart[product.id] ?? 0) + delta;
    if (next <= 0) {
      setState(() => _cart.remove(product.id));
      return;
    }
    if (next > product.quantity) {
      _notify('${product.name} has only ${product.quantity} in stock.');
      return;
    }
    setState(() => _cart[product.id] = next);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final allProducts = context.watch<InventoryCubit>().products;
    final cartProducts = _cart.entries
        .map(
          (entry) => (
            allProducts.where((p) => p.id == entry.key).firstOrNull,
            entry.value,
          ),
        )
        .where((entry) => entry.$1 != null)
        .toList();
    final count = _cart.values.fold<int>(0, (sum, quantity) => sum + quantity);
    final total = cartProducts.fold<double>(
      0,
      (sum, entry) => sum + entry.$1!.price * entry.$2,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scan products for bill'),
        actions: [
          IconButton(
            tooltip: 'Toggle flashlight',
            onPressed: () => _controller.toggleTorch(),
            icon: const Icon(Icons.flashlight_on_outlined),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          MobileScanner(
            controller: _controller,
            onDetect: _onDetect,
            errorBuilder: (context, error) => Center(
              child: Padding(
                padding: AppSizes.screenPadding,
                child: Text(
                  'Camera could not start. Check camera permission and try again.\n$error',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ),
          Positioned(
            top: 24,
            left: 24,
            right: 24,
            child: IgnorePointer(
              child: Container(
                height: 150,
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white, width: 3),
                  borderRadius: BorderRadius.circular(18),
                ),
              ),
            ),
          ),
          DraggableScrollableSheet(
            initialChildSize: .40,
            minChildSize: .28,
            maxChildSize: .78,
            snap: true,
            snapSizes: const [.40, .78],
            builder: (context, scrollController) => Material(
              elevation: 12,
              color: Theme.of(context).colorScheme.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(22),
              ),
              clipBehavior: Clip.antiAlias,
              child: CustomScrollView(
                controller: scrollController,
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(
                        AppSizes.md,
                        AppSizes.sm,
                        AppSizes.md,
                        AppSizes.xs,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .outlineVariant,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                          const SizedBox(height: AppSizes.sm),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Bill items ($count)',
                                  style: Theme.of(context).textTheme.titleMedium
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              Text(
                                'Ns ${total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSizes.xs),
                          Text(
                            'Scan another barcode to add a product',
                            style: TextStyle(
                              fontSize: 12,
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (cartProducts.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text('Scanned products will appear here'),
                      ),
                    )
                  else
                    SliverList.builder(
                      itemCount: cartProducts.length,
                      itemBuilder: (context, index) {
                        final (product, quantity) = cartProducts[index];
                        final item = product!;
                        return ListTile(
                          dense: true,
                          title: Text(
                            item.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          subtitle: Text(
                            'Ns ${item.price.toStringAsFixed(2)} each · Ns ${(item.price * quantity).toStringAsFixed(2)}',
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                onPressed: () => _changeQuantity(item, -1),
                                icon: const Icon(Icons.remove_circle_outline),
                              ),
                              Text(
                                '$quantity',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              IconButton(
                                onPressed: () => _changeQuantity(item, 1),
                                icon: const Icon(Icons.add_circle_outline),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: AppSizes.sm),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: AppSizes.screenPadding,
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              const SizedBox(width: AppSizes.md),
              Expanded(
                child: ElevatedButton(
                  onPressed: _cart.isEmpty
                      ? null
                      : () => Navigator.pop(
                          context,
                          _cart.entries
                              .map((entry) => MapEntry(entry.key, entry.value))
                              .toList(),
                        ),
                  child: const Text('Create Receipt'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
