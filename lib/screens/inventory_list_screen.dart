import 'package:material_ui/material_ui.dart';

import '../core/dummy_data.dart';
import '../core/theme/app_theme.dart';

class InventoryListScreen extends StatefulWidget {
  final bool isManagement;

  const InventoryListScreen({super.key, required this.isManagement});

  @override
  State<InventoryListScreen> createState() => _InventoryListScreenState();
}

class _InventoryListScreenState extends State<InventoryListScreen> {
  late List _items;

  @override
  void initState() {
    super.initState();
    _items = DummyData.inventoryItems.map((e) => Map.of(e)).toList();
  }

  void _updateQty(int index, int delta) {
    final current = _items[index]['quantity'] as int;
    if (current + delta < 0) return;
    setState(() {
      _items[index]['quantity'] = current + delta;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lowCount = _items.where((i) => i['quantity'] < i['minStock']).length;

    return ListView(
      padding: const EdgeInsets.all(16),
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
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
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
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Add new ingredient clicked (UI Preview)',
                            ),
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
        ...List.generate(_items.length, (index) {
          final item = _items[index];
          final isLow = item['quantity'] < item['minStock'];

          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            item['name'],
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.navy,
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
                        'Minimum ${item['minStock']} ${item['unit']}',
                        style: const TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),

                // Stepper Box
                Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.remove,
                          color: AppTheme.navy,
                          size: 18,
                        ),
                        onPressed: () => _updateQty(index, -1),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: const BoxDecoration(
                          border: Border.symmetric(
                            vertical: BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              '${item['quantity']}',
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
                          icon: const Icon(
                            Icons.add,
                            color: AppTheme.navy,
                            size: 18,
                          ),
                          onPressed: () => _updateQty(index, 1),
                        ),
                    ],
                  ),
                ),

                if (widget.isManagement) ...[
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline,
                      color: AppTheme.statusDanger,
                      size: 20,
                    ),
                    onPressed: () => setState(() => _items.removeAt(index)),
                  ),
                ],
              ],
            ),
          );
        }),
      ],
    );
  }
}
