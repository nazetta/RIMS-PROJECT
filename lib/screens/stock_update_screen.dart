import 'package:material_ui/material_ui.dart';

class StockUpdateScreen extends StatefulWidget {
  final Map<String, dynamic> item;
  final bool isManagement;

  const StockUpdateScreen({
    super.key,
    required this.item,
    required this.isManagement,
  });

  @override
  State<StockUpdateScreen> createState() => _StockUpdateScreenState();
}

class _StockUpdateScreenState extends State<StockUpdateScreen> {
  final _qtyController = TextEditingController();
  String _action = 'Deduct'; // Add, Deduct, Move

  @override
  void dispose() {
    _qtyController.dispose();
    super.dispose();
  }

  void _submitUpdate() {
    final qty = int.tryParse(_qtyController.text.trim());
    if (qty == null || qty <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter a valid number greater than zero.'),
        ),
      );
      return;
    }

    if (_action == 'Deduct' && qty > widget.item['quantity']) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Not enough stock available for this deduction.'),
        ),
      );
      return;
    }

    // TODO (Chan): Save stock update & movement log to Cloud Firestore (FR-03)
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '$_action $qty ${widget.item['unit']} recorded (UI Preview)',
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
              keyboardType: TextInputType.number,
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
