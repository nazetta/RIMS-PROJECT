import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/inventory_repository.dart';

class StockUpdateScreen extends ConsumerStatefulWidget {
  final Map<String, dynamic> item;
  final bool isManagement;

  const StockUpdateScreen({
    super.key,
    required this.item,
    required this.isManagement,
  });

  @override
  ConsumerState<StockUpdateScreen> createState() => _StockUpdateScreenState();
}

class _StockUpdateScreenState extends ConsumerState<StockUpdateScreen> {
  final _qtyController = TextEditingController();
  String _action = 'Deduct'; // Add, Deduct, Move

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  // Save the stock update to Firestore (FR-03)
  Future<void> _submitUpdate() async {
    final qty = double.tryParse(_qtyController.text.trim());
    if (qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number greater than zero.'),
        ),
      );
      return;
    }

    final currentQty = (widget.item['quantity'] as num?)?.toDouble() ?? 0.0;

    if (_action == 'Deduct' && qty > currentQty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not enough stock available for this deduction.'),
        ),
      );
      return;
    }

    final newQty = _action == 'Add'
        ? currentQty + qty
        : _action == 'Deduct'
        ? currentQty - qty
        : currentQty; // 'Move' keeps total quantity or adjust as needed

    await ref
        .read(inventoryRepositoryProvider)
        .updateStock(
          docId: widget.item['id'],
          newQuantity: newQty,
          reason: _action,
          updatedBy: widget.isManagement ? 'Admin' : 'Crew',
        );

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$_action $qty ${widget.item['unit']} saved to Firestore',
        ),
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update Stock')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.item['name'],
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text('Category: ${widget.item['category']}'),
                    Text(
                      'Current Stock: ${widget.item['quantity']} ${widget.item['unit']}',
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Action Type',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Add', label: Text('Add')),
                ButtonSegment(value: 'Deduct', label: Text('Deduct')),
                ButtonSegment(value: 'Move', label: Text('Move')),
              ],
              selected: {_action},
              onSelectionChanged: (val) => setState(() => _action = val.first),
            ),
            const SizedBox(height: 20),

            TextField(
              controller: _qtyController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: 'Quantity (${widget.item['unit']})',
                hintText: 'Enter quantity in ${widget.item['unit']}',
              ),
            ),
            const SizedBox(height: 24),

            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: _submitUpdate,
                child: const Text('Submit Update'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
