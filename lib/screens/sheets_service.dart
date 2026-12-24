import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;

/// Line-item DTO matching SDS Section 4.2 (`procurement_item`) and receipt rows.
class ProcurementItemDto {
  const ProcurementItemDto({
    required this.itemId,
    required this.quantity,
    required this.unitPrice,
    this.itemName = '',
  });

  final String itemId;
  final String itemName;
  final double quantity;
  final double unitPrice;

  Map<String, dynamic> toJson() => {
        'itemId': itemId,
        'itemName': itemName,
        'quantity': quantity,
        'unitPrice': unitPrice,
      };
}

/// Procurement/expense record aligned with SRS Section 3.5.3 and SDS Section 4.2.
class ExpenseRecord {
  const ExpenseRecord({
    required this.procurementId,
    required this.supplier,
    required this.totalCost,
    required this.purchaseDate,
    required this.userId,
    this.receiptReference = '',
    this.items = const [],
  });

  final String procurementId;
  final String supplier;
  final double totalCost;
  final DateTime purchaseDate;
  final String userId;
  final String receiptReference;
  final List<ProcurementItemDto> items;

  factory ExpenseRecord.fromMap(String id, Map<String, dynamic> data) {
    final rawDate =
        data['purchaseDate'] ?? data['purchase_date'] ?? data['date'];
    DateTime parsedDate;
    if (rawDate is DateTime) {
      parsedDate = rawDate;
    } else if (rawDate is String) {
      parsedDate = DateTime.tryParse(rawDate) ?? DateTime.now();
    } else if (rawDate != null &&
        rawDate.runtimeType.toString().contains('Timestamp')) {
      parsedDate = (rawDate as dynamic).toDate() as DateTime;
    } else {
      parsedDate = DateTime.now();
    }

    final rawCost =
        data['totalCost'] ?? data['total_cost'] ?? data['amount'] ?? 0;
    final totalCost = rawCost is num
        ? rawCost.toDouble()
        : double.tryParse(rawCost.toString()) ?? 0.0;

    final rawItems = data['items'];
    final items = rawItems is List
        ? rawItems
            .whereType()
            .map((raw) => Map<String, dynamic>.from(raw))
            .map(
              (m) => ProcurementItemDto(
                itemId: (m['itemId'] ?? m['item_id'] ?? '').toString(),
                itemName: (m['itemName'] ?? m['name'] ?? '').toString(),
                quantity: (m['quantity'] as num?)?.toDouble() ?? 0.0,
                unitPrice: (m['unitPrice'] as num?)?.toDouble() ?? 0.0,
              ),
            )
            .toList()
        : const <ProcurementItemDto>[];

    return ExpenseRecord(
      procurementId:
          (data['procurementId'] ?? data['procurement_id'] ?? id).toString(),
      supplier: (data['supplier'] ?? 'Unknown Supplier').toString(),
      totalCost: totalCost,
      purchaseDate: parsedDate,
      userId: (data['userId'] ?? data['user_id'] ?? '').toString(),
      receiptReference:
          (data['receiptReference'] ?? data['receipt_reference'] ?? '')
              .toString(),
      items: items,
    );
  }

  Map<String, dynamic> toSheetRow() => {
        'procurementId': procurementId,
        'supplier': supplier,
        'purchaseDate': purchaseDate.toIso8601String(),
        'totalCost': totalCost,
        'receiptReference': receiptReference,
        'userId': userId,
        'itemCount': items.length,
      };
}

/// Exception thrown when the Google Sheets webhook/proxy returns non-2xx.
class SheetsExportException implements Exception {
  const SheetsExportException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Service responsible for exporting confirmed procurement/expense records
/// to Google Sheets (FR-07, FR-AI-04, SDS Tables 5.1 & 6.2).
class SheetsService {
  SheetsService({
    required this.endpointUrl,
    http.Client? client,
    this.requestTimeout = const Duration(seconds: 15),
  }) : _client = client ?? http.Client();

  /// Proxy or Apps Script endpoint URL; never embed API keys in source code.
  final String endpointUrl;
  final http.Client _client;
  final Duration requestTimeout;

  /// Append-only export to satisfy BR-05 / DC-10 audit-trail immutability.
  Future<void> exportExpenses(
    List<ExpenseRecord> expenses, {
    String sheetName = 'ProcurementExpenses',
    bool appendOnly = true,
  }) async {
    if (expenses.isEmpty) {
      throw ArgumentError('No confirmed expenses to export.');
    }
    await _postPayload({
      'action': appendOnly ? 'append' : 'sync',
      'sheetName': sheetName,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'rows': expenses.map((e) => e.toSheetRow()).toList(),
    });
  }

  /// Syncs a reviewed receipt map from AI Scanner (UI-09 -> FR-AI-04 / FR-07).
  Future<void> syncReceipt(
    Map<String, dynamic> confirmedReceipt, {
    String sheetName = 'ProcurementExpenses',
  }) async {
    await _postPayload({
      'action': 'append_receipt',
      'sheetName': sheetName,
      'exportedAt': DateTime.now().toUtc().toIso8601String(),
      'receipt': confirmedReceipt,
    });
  }

  Future<void> _postPayload(Map<String, dynamic> payload) async {
    if (endpointUrl.trim().isEmpty) {
      throw StateError('Google Sheets export endpoint is not configured.');
    }

    final response = await _client
        .post(
          Uri.parse(endpointUrl.trim()),
          headers: const {'Content-Type': 'application/json'},
          body: jsonEncode(payload),
        )
        .timeout(requestTimeout);

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw SheetsExportException(
        'Sheets sync failed (${response.statusCode}): ${response.body}',
      );
    }
  }
}