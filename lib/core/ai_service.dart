import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReceiptItem {
  ReceiptItem({required this.name, required this.quantity, required this.price});
  String name;
  double quantity;
  double price; // line total, MYR

  factory ReceiptItem.fromJson(Map<String, dynamic> json) => ReceiptItem(
    name: (json['name'] ?? '').toString(),
    quantity: _number(json['quantity']),
    price: _number(json['price']),
  );
  Map<String, dynamic> toJson() => {'name': name, 'quantity': quantity, 'price': price};
}

double _number(dynamic value) {
  if (value is num) return value.toDouble();
  return double.tryParse(value?.toString() ?? '') ?? 0;
}

class ReceiptData {
  ReceiptData({required this.supplier, required this.invoice, required this.date,
    required this.total, required this.items});
  String supplier;
  String invoice;
  String date; // YYYY-MM-DD or blank
  double total;
  List<ReceiptItem> items;

  factory ReceiptData.fromJson(Map<String, dynamic> json) => ReceiptData(
    supplier: (json['supplier'] ?? '').toString(),
    invoice: (json['invoice'] ?? '').toString(),
    date: (json['date'] ?? '').toString(),
    total: _number(json['total']),
    items: ((json['items'] as List?) ?? [])
        .whereType<Map>()
        .map((item) => ReceiptItem.fromJson(Map<String, dynamic>.from(item)))
        .toList(),
  );
  Map<String, dynamic> toJson() => {
    'supplier': supplier, 'invoice': invoice, 'date': date,
    'total': total, 'items': items.map((e) => e.toJson()).toList(),
  };
}

class AiService {
  AiService({FirebaseFunctions? functions, FirebaseFirestore? firestore})
      : _functions = functions ?? FirebaseFunctions.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFunctions _functions;
  final FirebaseFirestore _firestore;

  Future<ReceiptData> analyze(Uint8List bytes, String mimeType) async {
    if (bytes.isEmpty || bytes.length > 8 * 1024 * 1024) {
      throw StateError('Choose an image smaller than 8 MB.');
    }
    final response = await _functions.httpsCallable('analyzeReceipt').call({
      'imageBase64': base64Encode(bytes),
      'mimeType': mimeType,
    });
    final data = response.data;
    if (data is! Map) throw const FormatException('Invalid AI response');
    return ReceiptData.fromJson(Map<String, dynamic>.from(data));
  }

  Future<String> saveReviewed(ReceiptData receipt) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in first.');
    if (receipt.supplier.trim().isEmpty || receipt.items.isEmpty ||
        receipt.items.any((i) => i.name.trim().isEmpty || i.quantity <= 0 || i.price < 0) ||
        receipt.total < 0) {
      throw StateError('Check supplier, items, quantities and amounts before saving.');
    }
    final ref = await _firestore.collection('scanned_receipts').add({
      ...receipt.toJson(),
      'createdBy': user.uid,
      'createdAt': FieldValue.serverTimestamp(),
      'status': 'reviewed',
      'inventoryApplied': false,
    });
    return ref.id;
  }
}
