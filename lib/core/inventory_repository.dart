import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// 1. Live stream of all inventory items
final inventoryStreamProvider =
    StreamProvider.autoDispose<List>((ref) {
  return FirebaseFirestore.instance
      .collection('inventory')
      .orderBy('name')
      .snapshots()
      .map((snapshot) => snapshot.docs
          .map((doc) => {'id': doc.id, ...doc.data()})
          .toList());
});

// 2. Derived stream for Low Stock items (FR-06)
final lowStockProvider = Provider.autoDispose<AsyncValue<List>>((ref) {
  return ref.watch(inventoryStreamProvider).whenData(
        (items) => items.where((item) {
          final qty = (item['quantity'] as num?)?.toInt() ?? 0;
          final threshold = (item['minThreshold'] as num?)?.toInt() ?? 10;
          return qty <= threshold;
        }).toList(),
      );
});

// 3. Repository for CRUD & Stock Movement (FR-03)
final inventoryRepositoryProvider = Provider((ref) => InventoryRepository());

class InventoryRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Future<void> addItem(Map<String, dynamic> data) async {
    await _db.collection('inventory').add({
      ...data,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
  }

  Future<void> updateStock({
    required String docId,
    required int newQuantity,
    required String reason,
    required String updatedBy,
  }) async {
    final batch = _db.batch();
    final itemRef = _db.collection('inventory').doc(docId);
    final logRef = _db.collection('stock_movements').doc();

    batch.update(itemRef, {
      'quantity': newQuantity,
      'lastUpdated': FieldValue.serverTimestamp(),
    });
    batch.set(logRef, {
      'itemId': docId,
      'newQuantity': newQuantity,
      'reason': reason,
      'updatedBy': updatedBy,
      'timestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Future<void> deleteItem(String docId) async {
    await _db.collection('inventory').doc(docId).delete();
  }
}