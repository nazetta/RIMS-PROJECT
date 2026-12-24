import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/inventory_repository.dart';
import '../core/theme/app_theme.dart';

class AddStockScreen extends ConsumerStatefulWidget {
  const AddStockScreen({super.key});

  @override
  ConsumerState<AddStockScreen> createState() => _AddStockScreenState();
}

class _AddStockScreenState extends ConsumerState<AddStockScreen> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();
  final _customCategoryController = TextEditingController();
  final _quantityController = TextEditingController();
  final _minStockController = TextEditingController();
  final _daysLeftController = TextEditingController();

  // Category dropdown state
  final List<String> _categoryOptions = [
    'Raw Ingredients',
    'Packaging',
    'Utensil',
    'Other',
  ];
  String _selectedCategory = 'Raw Ingredients';

  // Unit dropdown state (fixed options only)
  final List<String> _unitOptions = [
    'g',
    'kg',
    'ml',
    'L',
    'pcs',
  ];
  String _selectedUnit = 'kg';

  String _expiryStatus = 'Fresh';
  bool _isSaving = false;

  final List<String> _expiryOptions = [
    'Fresh',
    'Expiring Soon',
    'Expired',
    'N/A',
  ];

  @override
  void dispose() {
    _nameController.dispose();
    _customCategoryController.dispose();
    _quantityController.dispose();
    _minStockController.dispose();
    _daysLeftController.dispose();
    super.dispose();
  }

  Future<void> _submitStock() async {
    if (!_formKey.currentState!.validate() || _isSaving) return;

    setState(() => _isSaving = true);

    try {
      final qty = int.parse(_quantityController.text.trim());
      final minStock = int.parse(_minStockController.text.trim());
      final daysLeftText = _daysLeftController.text.trim();
      final daysLeft = daysLeftText.isEmpty ? null : int.parse(daysLeftText);

      final category = _selectedCategory == 'Other'
          ? _customCategoryController.text.trim()
          : _selectedCategory;

      final data = <String, dynamic>{
        'name': _nameController.text.trim(),
        'category': category,
        'quantity': qty,
        'minStock': minStock,
        'unit': _selectedUnit,
        'expiryStatus': _expiryStatus,
        'daysLeft': daysLeft,
      };

      await ref.read(inventoryRepositoryProvider).addItem(data);

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${data['name']} added to inventory.'),
          backgroundColor: AppTheme.statusGood,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to add stock item: $e'),
          backgroundColor: AppTheme.statusDanger,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Add New Stock'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Ingredient Name
              TextFormField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: 'Ingredient Name',
                  hintText: 'e.g. Fresh Milk',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) => (val == null || val.trim().isEmpty)
                    ? 'Please enter an ingredient name.'
                    : null,
              ),
              const SizedBox(height: 14),

              // Category Dropdown (with Other -> manual text field)
              DropdownButtonFormField<String>(
                initialValue: _selectedCategory,
                decoration: InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _categoryOptions
                    .map(
                      (cat) => DropdownMenuItem(
                        value: cat,
                        child: Text(cat),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedCategory = val);
                  }
                },
              ),
              if (_selectedCategory == 'Other') ...[
                const SizedBox(height: 12),
                TextFormField(
                  controller: _customCategoryController,
                  textCapitalization: TextCapitalization.words,
                  decoration: InputDecoration(
                    labelText: 'Specify Category',
                    hintText: 'e.g. Dairy, Cleaning Supplies',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  validator: (val) {
                    if (_selectedCategory == 'Other' &&
                        (val == null || val.trim().isEmpty)) {
                      return 'Please enter the new category name.';
                    }
                    return null;
                  },
                ),
              ],
              const SizedBox(height: 14),

              // Quantity & Min Stock Row
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _quantityController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Quantity',
                        hintText: 'e.g. 10',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        final parsed = int.tryParse(val?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid number.';
                        }
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _minStockController,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Min Stock',
                        hintText: 'e.g. 5',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      validator: (val) {
                        final parsed = int.tryParse(val?.trim() ?? '');
                        if (parsed == null || parsed < 0) {
                          return 'Enter a valid number.';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // Unit Dropdown (fixed options only)
              DropdownButtonFormField<String>(
                initialValue: _selectedUnit,
                decoration: InputDecoration(
                  labelText: 'Unit',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _unitOptions
                    .map(
                      (unit) => DropdownMenuItem(
                        value: unit,
                        child: Text(unit),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _selectedUnit = val);
                  }
                },
              ),
              const SizedBox(height: 14),

              // Expiry Status Dropdown
              DropdownButtonFormField<String>(
                initialValue: _expiryStatus,
                decoration: InputDecoration(
                  labelText: 'Expiry Status',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                items: _expiryOptions
                    .map(
                      (status) => DropdownMenuItem(
                        value: status,
                        child: Text(status),
                      ),
                    )
                    .toList(),
                onChanged: (val) {
                  if (val != null) {
                    setState(() => _expiryStatus = val);
                  }
                },
              ),
              const SizedBox(height: 14),

              // Days Left (optional)
              TextFormField(
                controller: _daysLeftController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: 'Days Left (optional)',
                  hintText: 'Leave blank for non-perishable items',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                validator: (val) {
                  final text = val?.trim() ?? '';
                  if (text.isEmpty) return null;
                  final parsed = int.tryParse(text);
                  if (parsed == null || parsed < 0) {
                    return 'Enter 0 or a positive number.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 24),

              // Save Stock Button
              SizedBox(
                height: 50,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _isSaving ? null : _submitStock,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.add_circle_outline),
                  label: Text(
                    _isSaving ? 'Saving...' : 'Save Stock',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}