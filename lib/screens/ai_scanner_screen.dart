import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../core/ai_service.dart';

class AiScannerScreen extends StatefulWidget {
  const AiScannerScreen({super.key});
  @override
  State<AiScannerScreen> createState() => _AiScannerScreenState();
}

class _AiScannerScreenState extends State<AiScannerScreen> {
  final _picker = ImagePicker();
  final _service = AiService();
  Uint8List? _image;
  String _mimeType = 'image/jpeg';
  ReceiptData? _receipt;
  bool _busy = false;
  String? _error;

  Future<void> _select(ImageSource source) async {
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 75,
        maxWidth: 1600,
      );
      if (file == null) {
        return;
      }
      final bytes = await file.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        throw StateError('Image must be under 8 MB.');
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _image = bytes;
        _mimeType = file.name.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        _receipt = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'Unable to select image: $e');
      }
    }
  }

  Future<void> _analyze() async {
    if (_image == null || _busy) {
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _service.analyze(_image!, _mimeType);
      if (mounted) {
        setState(() => _receipt = result);
      }
    } catch (e) {
      if (mounted) {
        setState(() => _error = 'AI analysis failed: $e');
      }
    } finally {
      if (mounted) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _review() async {
    final receipt = _receipt;
    if (receipt == null) {
      return;
    }
    final reviewed = await showModalBottomSheet<ReceiptData>(
      context: context,
      isScrollControlled: true,
      builder: (_) =>
          _ReviewReceiptSheet(receipt: receipt, onSave: _service.saveReviewed),
    );
    if (reviewed == null || !mounted) {
      return;
    }
    setState(() => _receipt = reviewed);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Reviewed receipt saved. Inventory not changed.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(
        'AI Receipt Scanner',
        style: Theme.of(context).textTheme.headlineSmall,
      ),
      const SizedBox(height: 12),
      if (_image == null)
        const SizedBox(
          height: 180,
          child: Card(
            child: Center(child: Text('Select a receipt image to begin')),
          ),
        )
      else
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.memory(_image!, height: 220, fit: BoxFit.contain),
        ),
      const SizedBox(height: 12),
      Wrap(
        spacing: 8,
        children: [
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _select(ImageSource.camera),
            icon: const Icon(Icons.camera_alt_outlined),
            label: const Text('Camera'),
          ),
          OutlinedButton.icon(
            onPressed: _busy ? null : () => _select(ImageSource.gallery),
            icon: const Icon(Icons.photo_library_outlined),
            label: const Text('Gallery'),
          ),
        ],
      ),
      const SizedBox(height: 12),
      FilledButton.icon(
        onPressed: _image == null || _busy ? null : _analyze,
        icon: const Icon(Icons.auto_awesome),
        label: const Text('Analyze Receipt'),
      ),
      if (_busy)
        const Padding(
          padding: EdgeInsets.all(12),
          child: Center(child: CircularProgressIndicator()),
        ),
      if (_error != null)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            _error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        ),
      if (_receipt != null) ...[
        const SizedBox(height: 16),
        Text(
          'AI result (not yet verified)',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        ListTile(
          title: Text(_receipt!.supplier),
          subtitle: Text('${_receipt!.invoice} • ${_receipt!.date}'),
          trailing: Text('RM ${_receipt!.total.toStringAsFixed(2)}'),
        ),
        for (final item in _receipt!.items)
          ListTile(
            title: Text(item.name),
            subtitle: Text('Qty: ${item.quantity}'),
            trailing: Text('RM ${item.price.toStringAsFixed(2)}'),
          ),
        const SizedBox(height: 8),
        FilledButton.icon(
          onPressed: _busy ? null : _review,
          icon: const Icon(Icons.edit_note),
          label: const Text('Review, Edit & Save'),
        ),
      ],
    ],
  );
}

class _ReviewReceiptSheet extends StatefulWidget {
  const _ReviewReceiptSheet({required this.receipt, required this.onSave});

  final ReceiptData receipt;
  final Future<void> Function(ReceiptData) onSave;

  @override
  State<_ReviewReceiptSheet> createState() => _ReviewReceiptSheetState();
}

class _ReviewReceiptSheetState extends State<_ReviewReceiptSheet> {
  static const _itemFieldPadding = EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 12,
  );

  late final TextEditingController _supplier;
  late final TextEditingController _invoice;
  late final TextEditingController _date;
  late final TextEditingController _total;
  late final List<List<TextEditingController>> _rows;
  final List<List<TextEditingController>> _removedRows = [];

  bool _saving = false;
  String? _sheetError;

  @override
  void initState() {
    super.initState();
    _supplier = TextEditingController(text: widget.receipt.supplier);
    _invoice = TextEditingController(text: widget.receipt.invoice);
    _date = TextEditingController(text: widget.receipt.date);
    _total = TextEditingController(
      text: widget.receipt.total.toStringAsFixed(2),
    );
    _rows = widget.receipt.items
        .map(
          (i) => [
            TextEditingController(text: i.name),
            TextEditingController(text: i.quantity.toString()),
            TextEditingController(text: i.price.toStringAsFixed(2)),
          ],
        )
        .toList();
  }

  @override
  void dispose() {
    _supplier.dispose();
    _invoice.dispose();
    _date.dispose();
    _total.dispose();
    for (final row in [..._rows, ..._removedRows]) {
      for (final controller in row) {
        controller.dispose();
      }
    }
    super.dispose();
  }

  void _removeRow(List<TextEditingController> row) {
    setState(() {
      _rows.remove(row);
      _removedRows.add(row);
    });
  }

  void _addRow() {
    setState(() {
      _rows.add([
        TextEditingController(),
        TextEditingController(text: '1'),
        TextEditingController(text: '0'),
      ]);
    });
  }

  Future<void> _submit() async {
    final amount = double.tryParse(_total.text.trim());
    final parsed = _rows
        .map(
          (r) => ReceiptItem(
            name: r[0].text.trim(),
            quantity: double.tryParse(r[1].text.trim()) ?? -1,
            price: double.tryParse(r[2].text.trim()) ?? -1,
          ),
        )
        .toList();

    if (_supplier.text.trim().isEmpty ||
        amount == null ||
        amount < 0 ||
        parsed.isEmpty ||
        parsed.any((i) => i.name.isEmpty || i.quantity <= 0 || i.price < 0)) {
      setState(() {
        _sheetError = 'Please correct supplier, total and item values.';
      });
      return;
    }

    final reviewed = ReceiptData(
      supplier: _supplier.text.trim(),
      invoice: _invoice.text.trim(),
      date: _date.text.trim(),
      total: amount,
      items: parsed,
    );

    setState(() {
      _saving = true;
      _sheetError = null;
    });

    try {
      await widget.onSave(reviewed);
      if (!mounted) {
        return;
      }
      Navigator.pop(context, reviewed);
    } catch (e) {
      if (mounted) {
        setState(() {
          _saving = false;
          _sheetError = 'Save failed: $e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.85,
        ),
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            20,
            16,
            MediaQuery.viewInsetsOf(context).bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Review scanned receipt',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  'AI can make mistakes. Check every field before saving.',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: _supplier,
                  decoration: const InputDecoration(labelText: 'Supplier'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _invoice,
                  decoration: const InputDecoration(labelText: 'Invoice'),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _date,
                  decoration: const InputDecoration(
                    labelText: 'Date (YYYY-MM-DD)',
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _total,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Receipt total (RM)',
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Items (price = line total)',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 12),
                for (final row in _rows)
                  Padding(
                    key: ObjectKey(row),
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 5,
                          child: TextField(
                            controller: row[0],
                            decoration: const InputDecoration(
                              labelText: 'Item',
                              isDense: true,
                              contentPadding: _itemFieldPadding,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: row[1],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'Qty',
                              isDense: true,
                              contentPadding: _itemFieldPadding,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: row[2],
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: const InputDecoration(
                              labelText: 'RM',
                              isDense: true,
                              contentPadding: _itemFieldPadding,
                            ),
                          ),
                        ),
                        IconButton(
                          visualDensity: VisualDensity.compact,
                          onPressed: _saving ? null : () => _removeRow(row),
                          icon: const Icon(Icons.delete_outline),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: _saving ? null : _addRow,
                  icon: const Icon(Icons.add),
                  label: const Text('Add item'),
                ),
                if (_sheetError != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      _sheetError!,
                      style: TextStyle(color: theme.colorScheme.error),
                    ),
                  ),
                const SizedBox(height: 8),
                FilledButton(
                  onPressed: _saving ? null : _submit,
                  child: const Text('Confirm & Save Receipt'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
