import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../core/theme/app_theme.dart';

class ExpenseRecord {
  const ExpenseRecord({
    required this.procurementId,
    required this.supplier,
    required this.totalCost,
    required this.purchaseDate,
    required this.userId,
    required this.receiptReference,
  });

  final String procurementId;
  final String supplier;
  final double totalCost;
  final DateTime purchaseDate;
  final String userId;
  final String receiptReference;

  factory ExpenseRecord.fromMap(String id, Map<String, dynamic> data) {
    final rawDate = data['purchase_date'];
    return ExpenseRecord(
      procurementId: data['procurement_id']?.toString() ?? id,
      supplier: data['supplier']?.toString() ?? '',
      totalCost: (data['total_cost'] as num?)?.toDouble() ?? 0,
      purchaseDate: rawDate is Timestamp ? rawDate.toDate() : DateTime.now(),
      userId: data['user_id']?.toString() ?? '',
      receiptReference: data['receipt_reference']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'procurement_id': procurementId,
        'supplier': supplier,
        'total_cost': totalCost,
        'purchase_date': purchaseDate.toIso8601String(),
        'user_id': userId,
        'receipt_reference': receiptReference,
      };
}

class SheetsService {
  const SheetsService({required this.endpointUrl});

  final String endpointUrl;

  Future<void> exportExpenses(
    List<ExpenseRecord> records, {
    required bool appendOnly,
  }) async {
    if (endpointUrl.isEmpty) {
      throw StateError('Google Sheets endpoint URL is not configured.');
    }

    final response = await http
        .post(
          Uri.parse(endpointUrl),
          headers: {'Content-Type': 'application/json'},
          body: jsonEncode({
            'appendOnly': appendOnly,
            'expenses': records.map((record) => record.toJson()).toList(),
          }),
        )
        .timeout(const Duration(seconds: 15));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw StateError('Google Sheets export returned ${response.statusCode}.');
    }
  }
}

/// UI-08: Expense Record Management screen aligned with FR-07, BR-05, DC-08,
/// DC-10, and the team's `AppTheme` / `material_ui` style.
class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({
    super.key,
    this.isManagement = true,
    this.sheetsEndpointUrl = const String.fromEnvironment('SHEETS_ENDPOINT_URL'),
  });

  final bool isManagement;
  final String sheetsEndpointUrl;

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  late final SheetsService _sheetsService = SheetsService(
    endpointUrl: widget.sheetsEndpointUrl,
  );

  bool _isExporting = false;
  bool _isSaving = false;
  List<ExpenseRecord> _latestRecords = const [];

  Stream<List<ExpenseRecord>> _procurementStream() {
    return _firestore
        .collection('procurement')
        .orderBy('purchase_date', descending: true)
        .snapshots()
        .map(
          (snap) => snap.docs
              .map((doc) => ExpenseRecord.fromMap(doc.id, doc.data()))
              .toList(),
        );
  }

  Future<void> _exportToGoogleSheets() async {
    if (_latestRecords.isEmpty) {
      _showSnack('No confirmed expense records available to export.');
      return;
    }

    setState(() => _isExporting = true);
    try {
      await _sheetsService.exportExpenses(_latestRecords, appendOnly: true);
      if (!mounted) return;
      _showSnack(
        'Exported ${_latestRecords.length} records to Google Sheets.',
        color: AppTheme.statusGood,
      );
    } on TimeoutException {
      if (!mounted) return;
      _showSnack(
        'No internet connection. Please connect to Wi-Fi or mobile data to export.',
        isError: true,
      );
    } on FirebaseException {
      if (!mounted) return;
      _showSnack(
        'No internet connection. Please connect to Wi-Fi or mobile data to export.',
        isError: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showSnack('Export failed: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  Future<void> _openSaveExpenseDialog() async {
    final supplierCtrl = TextEditingController();
    final costCtrl = TextEditingController();
    final receiptRefCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Record Procurement Expense'),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: supplierCtrl,
                  decoration: const InputDecoration(labelText: 'Supplier Name'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Required' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: costCtrl,
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(labelText: 'Total Cost (RM)'),
                  validator: (v) {
                    final parsed = double.tryParse(v?.trim() ?? '');
                    if (parsed == null || parsed <= 0) {
                      return 'Enter a positive number';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: receiptRefCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Receipt Reference (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.emerald),
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, true);
              }
            },
            child: const Text('Save Expense'),
          ),
        ],
      ),
    );

    final supplier = supplierCtrl.text.trim();
    final costText = costCtrl.text.trim();
    final receiptRef = receiptRefCtrl.text.trim();
    supplierCtrl.dispose();
    costCtrl.dispose();
    receiptRefCtrl.dispose();

    if (confirmed != true) return;

    final uid = _auth.currentUser?.uid ?? 'management_user';
    final totalCost = double.parse(costText);
    final now = DateTime.now();
    final record = ExpenseRecord(
      procurementId: 'PROC_${now.millisecondsSinceEpoch}',
      supplier: supplier,
      totalCost: totalCost,
      purchaseDate: now,
      userId: uid,
      receiptReference: receiptRef,
    );

    setState(() => _isSaving = true);
    try {
      await _firestore.collection('procurement').doc(record.procurementId).set({
        'procurement_id': record.procurementId,
        'supplier': record.supplier,
        'total_cost': record.totalCost,
        'purchase_date': Timestamp.fromDate(record.purchaseDate),
        'receipt_reference': record.receiptReference,
        'user_id': record.userId,
        'created_at': FieldValue.serverTimestamp(),
      });

      await _sheetsService.exportExpenses([record], appendOnly: true);

      if (!mounted) return;
      _showSnack(
        'Expense saved and exported to Google Sheets.',
        color: AppTheme.statusGood,
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      final msg = e.code == 'unavailable'
          ? 'No internet connection. Please connect to Wi-Fi or mobile data to save this expense.'
          : 'Please fill in all required fields with valid numbers.';
      _showSnack(msg, isError: true);
    } catch (_) {
      if (!mounted) return;
      _showSnack(
        'Expense saved in Firestore, but Google Sheets sync failed. Retry export.',
        isError: true,
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showSnack(String message, {bool isError = false, Color? color}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppTheme.statusDanger : (color ?? AppTheme.navy),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.isManagement) {
      return Scaffold(
        appBar: AppBar(title: const Text('Expenses')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Access restricted: Expense records are available to Management only.',
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Expense Management'),
        actions: [
          IconButton(
            tooltip: 'Export to Google Sheets',
            onPressed: _isExporting ? null : _exportToGoogleSheets,
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.upload_file_outlined),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppTheme.emerald,
        foregroundColor: Colors.white,
        onPressed: _isSaving ? null : _openSaveExpenseDialog,
        icon: const Icon(Icons.add),
        label: Text(_isSaving ? 'Saving...' : 'Save Expense'),
      ),
      body: StreamBuilder<List<ExpenseRecord>>(
        stream: _procurementStream(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Unable to load expenses: ${snapshot.error}'),
            );
          }

          final records = snapshot.data ?? const [];
          _latestRecords = records;
          final totalSpend = records.fold<double>(
            0,
            (double sum, r) => sum + r.totalCost,
          );

          return Column(
            children: [
              Container(
                margin: const EdgeInsets.all(16),
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppTheme.softBlueBg,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFDCE8FF)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Total Procurement Expenses',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: AppTheme.navy,
                            fontSize: 16,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${records.length} confirmed records (read-only audit trail)',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'RM ${totalSpend.toStringAsFixed(2)}',
                      style: const TextStyle(
                        color: AppTheme.navy,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: AppTheme.emerald,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: _isExporting ? null : _exportToGoogleSheets,
                    icon: const Icon(Icons.table_chart_outlined),
                    label: const Text('Export to Google Sheets'),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                child: records.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.receipt_long_outlined, size: 48),
                            SizedBox(height: 8),
                            Text('No procurement expenses recorded yet.'),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: records.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 10),
                        itemBuilder: (context, index) {
                          final r = records[index];
                          final dateLabel = r.purchaseDate
                              .toLocal()
                              .toString()
                              .split(' ')
                              .first;
                          return Container(
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: ListTile(
                              title: Text(
                                r.supplier,
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.navy,
                                ),
                              ),
                              subtitle: Text(
                                '${r.procurementId} • $dateLabel'
                                '${r.receiptReference.isNotEmpty ? ' • ${r.receiptReference}' : ''}',
                              ),
                              trailing: Text(
                                'RM ${r.totalCost.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  color: AppTheme.navy,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          );
        },
      ),
    );
  }
}