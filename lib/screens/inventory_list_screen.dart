import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/inventory_repository.dart';
import '../core/theme/app_theme.dart';
import 'add_stock_screen.dart';

class InventoryListScreen extends ConsumerStatefulWidget {
  final bool isManagement;

  const InventoryListScreen({super.key, required this.isManagement});

  @override
  ConsumerState<InventoryListScreen> createState() =>
      _InventoryListScreenState();
}

class _InventoryListScreenState extends ConsumerState<InventoryListScreen> {
  // Stores unsaved quantity changes: { docId: newQuantity }
  final Map<String, int> _draftQuantities = {};
  bool _isSaving = false;

  void _adjustDraft(String docId, int currentQty, int delta) {
    final nextQty = currentQty + delta;
    if (nextQty < 0) return;

    setState(() {
      _draftQuantities[docId] = nextQty;
    });
  }

  Future<void> _saveAllChanges(List<Map<String, dynamic>> items) async {
    if (_draftQuantities.isEmpty || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final repo = ref.read(inventoryRepositoryProvider);
      final updatedBy = widget.isManagement ? 'Admin' : 'Crew';

      for (final entry in _draftQuantities.entries) {
        final docId = entry.key;
        final newQty = entry.value;

        final originalItem = items.firstWhere(
          (i) => i['id'] == docId,
          orElse: () => <String, dynamic>{},
        );
        final originalQty = (originalItem['quantity'] as num?)?.toInt() ?? 0;

        // Skip if user changed it back to the original value
        if (newQty == originalQty) continue;

        final reason = newQty > originalQty ? 'Manual add' : 'Manual deduct';

        await repo.updateStock(
          docId: docId,
          newQuantity: newQty,
          reason: reason,
          updatedBy: updatedBy,
        );
      }

      if (!mounted) return;
      setState(() {
        _draftQuantities.clear();
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Stock changes saved.'),
          backgroundColor: AppTheme.statusGood,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save changes: $e'),
          backgroundColor: AppTheme.statusDanger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Future<void> _confirmDelete(String docId, String itemName) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete Item'),
        content: Text('Are you sure you want to delete "$itemName"?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.statusDanger,
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      if (!mounted) return;
      setState(() => _draftQuantities.remove(docId));
      await ref.read(inventoryRepositoryProvider).deleteItem(docId);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('"$itemName" deleted.'),
          backgroundColor: AppTheme.statusDanger,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return inventoryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading inventory: $err')),
      data: (items) {
        // Count how many items have unsaved differences from Firestore
        final pendingChangesCount = items.where((i) {
          final id = i['id'] as String;
          final original = (i['quantity'] as num?)?.toInt() ?? 0;
          return _draftQuantities.containsKey(id) &&
              _draftQuantities[id] != original;
        }).length;

        final hasChanges = pendingChangesCount > 0;

        // Live low-stock count reflects draft edits immediately
        final lowCount = items.where((i) {
          final id = i['id'] as String;
          final displayQty =
              _draftQuantities[id] ?? (i['quantity'] as num?)?.toInt() ?? 0;
          final minStock = (i['minStock'] as num?)?.toInt() ?? 0;
          return displayQty < minStock;
        }).length;

        return Stack(
          children: [
            ListView(
              // Extra bottom padding so the Save button doesn't cover the last card
              padding: EdgeInsets.fromLTRB(16, 16, 16, hasChanges ? 96 : 16),
              children: [
                // Top Warning Banner
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: AppTheme.warningBg,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppTheme.warningBorder),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFECD9),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: const Icon(
                          Icons.warning_rounded,
                          color: AppTheme.statusDanger,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '$lowCount',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.navy,
                            ),
                          ),
                          const Text(
                            'Ingredients below minimum level',
                            style: TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Section Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Current inventory',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.navy,
                          ),
                        ),
                        Text(
                          widget.isManagement
                              ? 'Admin can increase or decrease'
                              : 'Crew can decrease only',
                          style: const TextStyle(
                            color: Color(0xFF64748B),
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: widget.isManagement
                                ? AppTheme.softGreenBg
                                : AppTheme.softBlueBg,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            widget.isManagement ? 'Admin' : 'Crew',
                            style: TextStyle(
                              color: widget.isManagement
                                  ? AppTheme.statusGood
                                  : AppTheme.navy,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        if (widget.isManagement) ...[
                          const SizedBox(width: 8),
                          Container(
                            decoration: BoxDecoration(
                              color: AppTheme.emerald,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: IconButton(
                              icon: const Icon(Icons.add, color: Colors.white),
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => const AddStockScreen(),
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),

                // Inventory Cards
                ...List.generate(items.length, (index) {
                  final item = items[index];
                  final docId = item['id'] as String;
                  final originalQty = (item['quantity'] as num?)?.toInt() ?? 0;
                  final displayQty = _draftQuantities[docId] ?? originalQty;
                  final minStock = (item['minStock'] as num?)?.toInt() ?? 0;
                  final isLow = displayQty < minStock;
                  final isEdited = displayQty != originalQty;

                  return Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: isEdited
                            ? AppTheme.emerald
                            : const Color(0xFFE2E8F0),
                        width: isEdited ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      item['name'],
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                  ),
                                  if (isLow) ...[
                                    const SizedBox(width: 8),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFFEE2E2),
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: const Text(
                                        'Low',
                                        style: TextStyle(
                                          color: AppTheme.statusDanger,
                                          fontSize: 11,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Minimum $minStock ${item['unit']}${isEdited ? ' (was $originalQty)' : ''}',
                                style: TextStyle(
                                  color: isEdited
                                      ? AppTheme.statusGood
                                      : const Color(0xFF64748B),
                                  fontSize: 13,
                                  fontWeight: isEdited
                                      ? FontWeight.w600
                                      : FontWeight.normal,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),

                        // Stepper Box
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 34,
                                  minHeight: 34,
                                ),
                                style: IconButton.styleFrom(
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                  Icons.remove,
                                  color: AppTheme.navy,
                                  size: 18,
                                ),
                                onPressed: () =>
                                    _adjustDraft(docId, displayQty, -1),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 4,
                                ),
                                decoration: const BoxDecoration(
                                  border: Border.symmetric(
                                    vertical: BorderSide(
                                      color: Color(0xFFE2E8F0),
                                    ),
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Text(
                                      '$displayQty',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppTheme.navy,
                                        fontSize: 15,
                                      ),
                                    ),
                                    Text(
                                      item['unit'],
                                      style: const TextStyle(
                                        fontSize: 10,
                                        color: Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (widget.isManagement)
                                IconButton(
                                  padding: EdgeInsets.zero,
                                  constraints: const BoxConstraints(
                                    minWidth: 34,
                                    minHeight: 34,
                                  ),
                                  style: IconButton.styleFrom(
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  icon: const Icon(
                                    Icons.add,
                                    color: AppTheme.navy,
                                    size: 18,
                                  ),
                                  onPressed: () =>
                                      _adjustDraft(docId, displayQty, 1),
                                ),
                            ],
                          ),
                        ),

                        if (widget.isManagement) ...[
                          const SizedBox(width: 4),
                          IconButton(
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 34,
                            ),
                            style: IconButton.styleFrom(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppTheme.statusDanger,
                              size: 20,
                            ),
                            onPressed: () => _confirmDelete(
                              docId,
                              item['name']?.toString() ?? 'this item',
                            ),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            ),

            // Floating Save Changes Bar (appears only when there are unsaved edits)
            if (hasChanges)
              Positioned(
                left: 16,
                right: 16,
                bottom: 16,
                child: SafeArea(
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            backgroundColor: Colors.white,
                            foregroundColor: AppTheme.navy,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSaving
                              ? null
                              : () => setState(() => _draftQuantities.clear()),
                          child: const Text(
                            'Discard',
                            style: TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppTheme.emerald,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: _isSaving
                              ? null
                              : () => _saveAllChanges(
                                  items.cast<Map<String, dynamic>>(),
                                ),
                          icon: _isSaving
                              ? const SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_rounded),
                          label: Text(
                            _isSaving
                                ? 'Saving...'
                                : 'Save Changes ($pendingChangesCount)',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
