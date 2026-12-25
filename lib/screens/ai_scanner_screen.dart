import 'dart:typed_data';

// ignore: deprecated_member_use
import 'package:material_ui/material_ui.dart';
import 'package:image_picker/image_picker.dart';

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
      if (file == null) return;
      final bytes = await file.readAsBytes();
      if (bytes.length > 8 * 1024 * 1024) {
        throw StateError('Image must be under 8 MB.');
      }
      if (!mounted) return;
      setState(() {
        _image = bytes;
        _mimeType = file.name.toLowerCase().endsWith('.png')
            ? 'image/png'
            : 'image/jpeg';
        _receipt = null;
        _error = null;
      });
    } catch (e) {
      if (mounted) setState(() => _error = 'Unable to select image: $e');
    }
  }

  Future<void> _analyze() async {
    if (_image == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final result = await _service.analyze(_image!, _mimeType);
      if (mounted) setState(() => _receipt = result);
    } catch (e) {
      if (mounted) setState(() => _error = 'AI analysis failed: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _review() async {
    final receipt = _receipt;
    if (receipt == null) return;
    final supplier = TextEditingController(text: receipt.supplier);
    final invoice = TextEditingController(text: receipt.invoice);
    final date = TextEditingController(text: receipt.date);
    final total = TextEditingController(text: receipt.total.toStringAsFixed(2));
    final rows = receipt.items
        .map(
          (i) => [
            TextEditingController(text: i.name),
            TextEditingController(text: i.quantity.toString()),
            TextEditingController(text: i.price.toStringAsFixed(2)),
          ],
        )
        .toList();
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (sheetContext) => StatefulBuilder(
          builder: (sheetContext, updateSheet) => SafeArea(
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.viewInsetsOf(sheetContext).bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Review scanned receipt',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Text(
                      'AI can make mistakes. Check every field before saving.',
                    ),
                    TextField(
                      controller: supplier,
                      decoration: const InputDecoration(labelText: 'Supplier'),
                    ),
                    TextField(
                      controller: invoice,
                      decoration: const InputDecoration(labelText: 'Invoice'),
                    ),
                    TextField(
                      controller: date,
                      decoration: const InputDecoration(
                        labelText: 'Date (YYYY-MM-DD)',
                      ),
                    ),
                    TextField(
                      controller: total,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Receipt total (RM)',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('Items (price = line total)'),
                    for (final row in rows)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextField(
                                controller: row[0],
                                decoration: const InputDecoration(
                                  labelText: 'Item',
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: row[1],
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Qty',
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              flex: 2,
                              child: TextField(
                                controller: row[2],
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'RM',
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: () =>
                                  updateSheet(() => rows.remove(row)),
                              icon: const Icon(Icons.delete_outline),
                            ),
                          ],
                        ),
                      ),
                    TextButton.icon(
                      onPressed: () => updateSheet(
                        () => rows.add([
                          TextEditingController(),
                          TextEditingController(text: '1'),
                          TextEditingController(text: '0'),
                        ]),
                      ),
                      icon: const Icon(Icons.add),
                      label: const Text('Add item'),
                    ),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final amount = double.tryParse(total.text.trim());
                              final parsed = rows
                                  .map(
                                    (r) => ReceiptItem(
                                      name: r[0].text.trim(),
                                      quantity:
                                          double.tryParse(r[1].text.trim()) ??
                                          -1,
                                      price:
                                          double.tryParse(r[2].text.trim()) ??
                                          -1,
                                    ),
                                  )
                                  .toList();
                              if (supplier.text.trim().isEmpty ||
                                  amount == null ||
                                  amount < 0 ||
                                  parsed.isEmpty ||
                                  parsed.any(
                                    (i) =>
                                        i.name.isEmpty ||
                                        i.quantity <= 0 ||
                                        i.price < 0,
                                  )) {
                                ScaffoldMessenger.of(sheetContext).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Please correct supplier, total and item values.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              final reviewed = ReceiptData(
                                supplier: supplier.text.trim(),
                                invoice: invoice.text.trim(),
                                date: date.text.trim(),
                                total: amount,
                                items: parsed,
                              );
                              updateSheet(() => _busy = true);
                              try {
                                await _service.saveReviewed(reviewed);
                                if (!mounted) return;
                                setState(() => _receipt = reviewed);
                                if (sheetContext.mounted) {
                                  Navigator.pop(sheetContext);
                                }
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Reviewed receipt saved. Inventory not changed.',
                                    ),
                                  ),
                                );
                              } catch (e) {
                                if (sheetContext.mounted) {
                                  ScaffoldMessenger.of(
                                    sheetContext,
                                  ).showSnackBar(
                                    SnackBar(content: Text('Save failed: $e')),
                                  );
                                }
                              } finally {
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                      child: const Text('Confirm & Save Receipt'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    } finally {
      supplier.dispose();
      invoice.dispose();
      date.dispose();
      total.dispose();
      for (final row in rows) {
        for (final c in row) {
          c.dispose();
        }
      }
    }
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
        FilledButton.icon(
          onPressed: _busy ? null : _review,
          icon: const Icon(Icons.edit_note),
          label: const Text('Review, Edit & Save'),
        ),
      ],
    ],
  );
}
