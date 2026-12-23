import 'package:material_ui/material_ui.dart';

import '../core/dummy_data.dart';
import '../core/theme/app_theme.dart';
import 'stock_update_screen.dart';

class LowStockScreen extends StatelessWidget {
  const LowStockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final lowItems =
        DummyData.inventoryItems
            .where((i) => (i['quantity'] as int) <= (i['minStock'] as int))
            .toList()
          ..sort(
            (a, b) => (a['quantity'] as int).compareTo(b['quantity'] as int),
          );

    return Scaffold(
      appBar: AppBar(title: const Text('Low-Stock & Restock Alerts')),
      body: lowItems.isEmpty
          ? const Center(
              child: Text(
                'All stock levels are healthy. Nothing needs restocking right now.',
              ),
            )
          : ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: lowItems.length,
              separatorBuilder: (_, _) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final item = lowItems[index];
                final current = item['quantity'] as int;
                final minStock = item['minStock'] as int;
                final deficit = minStock - current;
                final progress = minStock == 0
                    ? 0.0
                    : (current / minStock).clamp(0.0, 1.0);

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              item['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                            Text(
                              current == 0 ? 'Out of Stock' : 'Low Stock',
                              style: const TextStyle(
                                color: AppTheme.statusDanger,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Current: $current ${item['unit']}  |  Minimum: $minStock ${item['unit']}',
                        ),
                        const SizedBox(height: 8),
                        LinearProgressIndicator(
                          value: progress,
                          color: AppTheme.statusDanger,
                          backgroundColor: Colors.grey[300],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Restock needed: +$deficit ${item['unit']}',
                              style: TextStyle(
                                color: Colors.grey[700],
                                fontSize: 13,
                              ),
                            ),
                            TextButton(
                              onPressed: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (_) => StockUpdateScreen(
                                      item: item,
                                      isManagement: true,
                                    ),
                                  ),
                                );
                              },
                              child: const Text('Restock'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
