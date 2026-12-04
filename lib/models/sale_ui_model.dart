import '../core/constants/app_strings.dart';

/// A receipt keeps the values at the time of sale, even if a product changes.
class SaleUiModel {
  const SaleUiModel({
    required this.id,
    required this.customerName,
    required this.address,
    required this.phone,
    required this.date,
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
    this.lineItems,
  });

  final String id;
  final String customerName;
  final String address;
  final String phone;
  final DateTime date;
  final String productId;
  final String productName;
  final String imageUrl;
  final String unit;
  final int quantity;
  final double unitPrice;
  final List<SaleLineItem>? lineItems;
  List<SaleLineItem> get items =>
      lineItems ??
      [
        SaleLineItem(
          productId: productId,
          productName: productName,
          imageUrl: imageUrl,
          unit: unit,
          quantity: quantity,
          unitPrice: unitPrice,
        ),
      ];

  bool matchesSearch(String query) {
    final value = query.trim().toLowerCase();
    final digits = value.replaceAll(RegExp(r'\D'), '');
    return value.isEmpty ||
        customerName.toLowerCase().contains(value) ||
        id.toLowerCase().contains(
          value.startsWith('#') ? value.substring(1) : value,
        ) ||
        phone.toLowerCase().contains(value) ||
        (digits.isNotEmpty &&
            RegExp(r'^[+0-9 ()-]+$').hasMatch(value) &&
            phone.replaceAll(RegExp(r'\D'), '').contains(digits));
  }

  double get totalAmount =>
      items.fold(0, (sum, item) => sum + item.totalAmount);
  String get formattedDate =>
      '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';

  String get receiptText =>
      '''${AppStrings.appName}
Sales Receipt #$id
Date: $formattedDate

Customer: $customerName
Address: $address
Phone: $phone

${items.map((item) => '${item.productName}\n${item.quantity} ${item.unit} x Ns ${item.unitPrice.toStringAsFixed(2)}').join('\n')}
Total: Ns ${totalAmount.toStringAsFixed(2)}

Thank you for your purchase!''';
}

class SaleLineItem {
  const SaleLineItem({
    required this.productId,
    required this.productName,
    required this.imageUrl,
    required this.unit,
    required this.quantity,
    required this.unitPrice,
  });
  final String productId, productName, imageUrl, unit;
  final int quantity;
  final double unitPrice;
  double get totalAmount => quantity * unitPrice;
  Map<String, dynamic> toMap() => {
    'productId': productId,
    'productName': productName,
    'imageUrl': imageUrl,
    'unit': unit,
    'quantity': quantity,
    'unitPrice': unitPrice,
  };
  factory SaleLineItem.fromMap(Map<String, dynamic> d) => SaleLineItem(
    productId: d['productId'] as String? ?? '',
    productName: d['productName'] as String? ?? '',
    imageUrl: d['imageUrl'] as String? ?? '',
    unit: d['unit'] as String? ?? '',
    quantity: (d['quantity'] as num? ?? 0).toInt(),
    unitPrice: (d['unitPrice'] as num? ?? 0).toDouble(),
  );
}
