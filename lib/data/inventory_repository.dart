import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/product_ui_model.dart';
import '../models/sale_ui_model.dart';
import 'firestore_codec.dart';

abstract class InventoryRepository {
  Stream<List<ProductUiModel>> watchProducts();
  Stream<List<String>> watchCategories();
  Stream<List<SaleUiModel>> watchSales();
  Future<void> save(ProductUiModel product, {ProductUiModel? previous});
  Future<void> remove(String id);
  Future<void> changeStock(
    String id,
    int quantity, {
    bool increment = false,
    String? note,
  });
  Future<bool> addCategory(String name);
  Future<bool> deleteCategory(String name);
  Future<SaleUiModel> updateSale(SaleUiModel sale);
  Future<void> deleteSale(String id);
  Future<SaleUiModel> recordSale(
    String id,
    int quantity, {
    required String customerName,
    required String address,
    required String phone,
    required DateTime date,
  });
  Future<SaleUiModel> recordCart(
    List<MapEntry<String, int>> cart, {
    required String customerName,
    required String address,
    required String phone,
    required DateTime date,
  });
}

class FirestoreInventoryRepository implements InventoryRepository {
  FirestoreInventoryRepository(this.db, this.uid);
  final FirebaseFirestore db;
  final String uid;

  @override
  Future<SaleUiModel> updateSale(SaleUiModel sale) async {
    if (sale.quantity <= 0 ||
        sale.customerName.trim().isEmpty ||
        sale.address.trim().isEmpty ||
        sale.phone.trim().isEmpty) {
      throw StateError('Enter valid customer and sale details.');
    }
    final ref = db.collection('sales').doc(sale.id);
    return db.runTransaction((t) async {
      final snapshot = await t.get(ref);
      if (!snapshot.exists) throw StateError('Receipt was deleted.');
      final current = saleFromMap(ref.id, snapshot.data()!);
      final productRef = db.collection('products').doc(current.productId);
      final product = await t.get(productRef);
      final difference = current.quantity - sale.quantity;
      if (difference != 0) {
        if (!product.exists) {
          throw StateError(
            'Product no longer available. Quantity cannot be changed.',
          );
        }
        final before = (product.data()!['quantity'] as num).toInt();
        if (before + difference < 0) {
          throw StateError('Not enough stock available.');
        }
        t.update(productRef, {'quantity': before + difference});
        _history(
          t,
          current.productId,
          before,
          before + difference,
          'sale edited',
        );
      }
      final updated = SaleUiModel(
        id: current.id,
        customerName: sale.customerName.trim(),
        address: sale.address.trim(),
        phone: sale.phone.trim(),
        date: current.date,
        productId: current.productId,
        productName: current.productName,
        imageUrl: current.imageUrl,
        unit: current.unit,
        quantity: sale.quantity,
        unitPrice: current.unitPrice,
      );
      t.update(ref, saleToMap(updated));
      return updated;
    });
  }

  @override
  Future<void> deleteSale(String id) async {
    final ref = db.collection('sales').doc(id);
    await db.runTransaction((t) async {
      final snapshot = await t.get(ref);
      if (!snapshot.exists) return;
      final sale = saleFromMap(ref.id, snapshot.data()!);
      final refs = sale.items
          .map((item) => db.collection('products').doc(item.productId))
          .toList();
      final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final ref in refs) {
        snapshots.add(await t.get(ref));
      }
      for (var i = 0; i < refs.length; i++) {
        if (!snapshots[i].exists) continue;
        final item = sale.items[i];
        final before = (snapshots[i].data()!['quantity'] as num).toInt();
        t.update(refs[i], {'quantity': before + item.quantity});
        _history(
          t,
          item.productId,
          before,
          before + item.quantity,
          'sale deleted',
        );
      }
      t.delete(ref);
    });
  }

  @override
  Stream<List<ProductUiModel>> watchProducts() => db
      .collection('products')
      .snapshots()
      .map((s) => s.docs.map((d) => productFromMap(d.id, d.data())).toList());
  @override
  Stream<List<String>> watchCategories() => db
      .collection('categories')
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => d.data()['name'] as String).toSet().toList()
              ..sort(),
      );
  @override
  Stream<List<SaleUiModel>> watchSales() => db
      .collection('sales')
      .snapshots()
      .map(
        (s) =>
            s.docs.map((d) => saleFromMap(d.id, d.data())).toList()
              ..sort((a, b) => a.date.compareTo(b.date)),
      );

  void _history(
    Transaction t,
    String id,
    int before,
    int after,
    String reason,
  ) {
    t.set(db.collection('stock_history').doc(), {
      'productId': id,
      'previousQuantity': before,
      'quantity': after,
      'change': after - before,
      'reason': reason,
      'adminId': uid,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> save(ProductUiModel product, {ProductUiModel? previous}) async {
    final ref = product.id.isEmpty
        ? db.collection('products').doc()
        : db.collection('products').doc(product.id);
    await db.runTransaction((t) async {
      final snapshot = await t.get(ref);
      if (previous != null && !snapshot.exists) {
        throw StateError('Product was deleted.');
      }
      final current = snapshot.exists
          ? productFromMap(ref.id, snapshot.data()!)
          : null;
      if (previous != null && current?.quantity != previous.quantity) {
        throw StateError('Stock changed. Reopen the product before editing.');
      }
      t.set(ref, productToMap(product));
      if (current == null || current.quantity != product.quantity) {
        _history(
          t,
          ref.id,
          current?.quantity ?? 0,
          product.quantity,
          current == null ? 'created' : 'edited',
        );
      }
    });
  }

  @override
  Future<void> changeStock(
    String id,
    int quantity, {
    bool increment = false,
    String? note,
  }) async {
    if (quantity < 0) throw StateError('Quantity cannot be negative.');
    final ref = db.collection('products').doc(id);
    await db.runTransaction((t) async {
      final s = await t.get(ref);
      if (!s.exists) throw StateError('Product no longer available.');
      final before = (s.data()!['quantity'] as num).toInt();
      final after = increment ? before + quantity : quantity;
      t.update(ref, {'quantity': after, if (note != null) 'note': note.trim()});
      _history(t, id, before, after, increment ? 'restocked' : 'adjusted');
    });
  }

  @override
  Future<void> remove(String id) async {
    final ref = db.collection('products').doc(id);
    await db.runTransaction((t) async {
      final s = await t.get(ref);
      if (!s.exists) return;
      _history(t, id, (s.data()!['quantity'] as num).toInt(), 0, 'deleted');
      t.delete(ref);
    });
  }

  @override
  Future<bool> addCategory(String name) async {
    final value = name.trim();
    if (value.isEmpty) return false;
    final ref = db
        .collection('categories')
        .doc(Uri.encodeComponent(value.toLowerCase()));
    return db.runTransaction((t) async {
      final s = await t.get(ref);
      if (s.exists) return false;
      t.set(ref, {'name': value, 'createdAt': FieldValue.serverTimestamp()});
      return true;
    });
  }

  @override
  Future<bool> deleteCategory(String name) async {
    final value = name.trim();
    final categoryRef = db
        .collection('categories')
        .doc(Uri.encodeComponent(value.toLowerCase()));
    final products = await db
        .collection('products')
        .where('category', isEqualTo: value)
        .get();
    for (var start = 0; start < products.docs.length; start += 450) {
      final batch = db.batch();
      final end = (start + 450).clamp(0, products.docs.length);
      for (final product in products.docs.sublist(start, end)) {
        batch.update(product.reference, {'category': ''});
      }
      await batch.commit();
    }
    await categoryRef.delete();
    return true;
  }

  @override
  Future<SaleUiModel> recordSale(
    String id,
    int quantity, {
    required String customerName,
    required String address,
    required String phone,
    required DateTime date,
  }) async {
    return recordCart(
      [MapEntry(id, quantity)],
      customerName: customerName,
      address: address,
      phone: phone,
      date: date,
    );
  }

  @override
  Future<SaleUiModel> recordCart(
    List<MapEntry<String, int>> cart, {
    required String customerName,
    required String address,
    required String phone,
    required DateTime date,
  }) async {
    if (cart.isEmpty ||
        cart.any((e) => e.value <= 0) ||
        customerName.trim().isEmpty ||
        address.trim().isEmpty ||
        phone.trim().isEmpty) {
      throw StateError('Enter valid customer and sale details.');
    }
    final merged = <String, int>{};
    for (final item in cart) {
      merged[item.key] = (merged[item.key] ?? 0) + item.value;
    }
    final refs = merged.keys
        .map((id) => db.collection('products').doc(id))
        .toList();
    final saleRef = db.collection('sales').doc();
    return db.runTransaction((t) async {
      final snapshots = <DocumentSnapshot<Map<String, dynamic>>>[];
      for (final ref in refs) {
        snapshots.add(await t.get(ref));
      }
      final products = <String, ProductUiModel>{};
      for (var i = 0; i < refs.length; i++) {
        final snapshot = snapshots[i];
        if (!snapshot.exists) throw StateError('Product no longer available.');
        final p = productFromMap(refs[i].id, snapshot.data()!);
        if (p.quantity < merged[p.id]!) {
          throw StateError('Not enough stock for ${p.name}.');
        }
        products[p.id] = p;
      }
      final items = products.values
          .map(
            (p) => SaleLineItem(
              productId: p.id,
              productName: p.name,
              imageUrl: p.imageUrl,
              unit: p.unit,
              quantity: merged[p.id]!,
              unitPrice: p.price,
            ),
          )
          .toList();
      final first = items.first;
      final sale = SaleUiModel(
        id: saleRef.id,
        customerName: customerName.trim(),
        address: address.trim(),
        phone: phone.trim(),
        date: date,
        productId: first.productId,
        productName: first.productName,
        imageUrl: first.imageUrl,
        unit: first.unit,
        quantity: first.quantity,
        unitPrice: first.unitPrice,
        lineItems: items,
      );
      t.set(saleRef, {
        ...saleToMap(sale),
        'adminId': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });
      for (final p in products.values) {
        t.update(db.collection('products').doc(p.id), {
          'quantity': p.quantity - merged[p.id]!,
        });
        _history(t, p.id, p.quantity, p.quantity - merged[p.id]!, 'sale');
      }
      return sale;
    });
  }
}
