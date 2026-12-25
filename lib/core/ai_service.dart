import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ReceiptItem {
  ReceiptItem({
    required this.name,
    required this.quantity,
    required this.price,
  });
  String name;
  double quantity;
  double price;
  factory ReceiptItem.fromJson(Map<String, dynamic> m) => ReceiptItem(
    name: '${m['name'] ?? ''}',
    quantity: (m['quantity'] as num).toDouble(),
    price: (m['price'] as num).toDouble(),
  );
  Map<String, dynamic> toJson() => {
    'name': name,
    'quantity': quantity,
    'price': price,
  };
}

class ReceiptData {
  ReceiptData({
    required this.supplier,
    required this.invoice,
    required this.date,
    required this.total,
    required this.items,
  });
  String supplier, invoice, date;
  double total;
  List<ReceiptItem> items;
  factory ReceiptData.fromJson(Map<String, dynamic> m) => ReceiptData(
    supplier: '${m['supplier'] ?? ''}',
    invoice: '${m['invoice'] ?? ''}',
    date: '${m['date'] ?? ''}',
    total: (m['total'] as num).toDouble(),
    items: (m['items'] as List)
        .map((e) => ReceiptItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
  );
  Map<String, dynamic> toJson() => {
    'supplier': supplier,
    'invoice': invoice,
    'date': date,
    'total': total,
    'items': items.map((e) => e.toJson()).toList(),
  };
}

class AiService {
  AiService({String? baseUrl, FirebaseFirestore? firestore})
    : _baseUrl =
          baseUrl ??
          const String.fromEnvironment(
            'RIMS_AI_URL',
            defaultValue: 'https://rims-ai-proxy.bafiq27.workers.dev',
          ),
      _firestore = firestore ?? FirebaseFirestore.instance;
  final String _baseUrl;
  final FirebaseFirestore _firestore;
  Future<ReceiptData> analyze(Uint8List bytes, String mimeType) async {
    if (bytes.isEmpty || bytes.length > 8 * 1024 * 1024) {
      throw StateError('Select an image under 8 MB');
    }
    final response = await http
        .post(
          Uri.parse('$_baseUrl/analyze'),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'imageBase64': base64Encode(bytes),
            'mimeType': mimeType,
          }),
        )
        .timeout(const Duration(seconds: 60));
    final body = jsonDecode(response.body);
    if (response.statusCode != 200 || body is! Map) {
      throw StateError('Local AI server error: ${response.statusCode}');
    }
    return ReceiptData.fromJson(Map<String, dynamic>.from(body));
  }

  Future<String> saveReviewed(ReceiptData receipt) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) throw StateError('Please sign in first');
    if (receipt.supplier.trim().isEmpty ||
        receipt.items.isEmpty ||
        receipt.total < 0 ||
        receipt.items.any(
          (i) => i.name.trim().isEmpty || i.quantity <= 0 || i.price < 0,
        )) {
      throw StateError('Review receipt fields before saving');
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
