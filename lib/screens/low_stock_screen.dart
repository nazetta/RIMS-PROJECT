import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/inventory_repository.dart';
import '../core/theme/app_theme.dart';
import 'stock_update_screen.dart';

class LowStockScreen extends ConsumerWidget {
  const LowStockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Low-Stock & Restock Alerts')),
      body: inventoryAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, _) => Center(child: Text('Error: $err')),
        data: (items) {
          final lowItems =
              items
                  .where(
                    (i) =>
                        ((i['quantity'] as num?)?.toDouble() ?? 0.0) <=
                        ((i['minStock'] as num?)?.toDouble() ?? 0.0),
                  )
                  .toList()
                ..sort(
                  (a, b) => ((a['quantity'] as num?)?.toDouble() ?? 0.0)
                      .compareTo((b['quantity'] as num?)?.toDouble() ?? 0.0),
                );

          if (lowItems.isEmpty) {
            return const Center(
              child: Text(
                'All stock levels are healthy. Nothing needs restocking right now.',
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: lowItems.length,
            separatorBuilder: (_, _) => const SizedBox(height: 10),
            itemBuilder: (context, index) {
              final item = lowItems[index];
              final current = (item['quantity'] as num?)?.toDouble() ?? 0.0;
              final minStock = (item['minStock'] as num?)?.toDouble() ?? 0.0;
              final deficit = minStock - current;

              String formatQuantity(double value) {
                return value == value.roundToDouble()
                    ? value.toInt().toString()
                    : value.toString();
              }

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
                        'Current: ${formatQuantity(current)} ${item['unit']}  |  Minimum: ${formatQuantity(minStock)} ${item['unit']}',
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
                            'Restock needed: +${formatQuantity(deficit)} ${item['unit']}',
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
          );
        }, //Close data: (items) {
      ), //Close body: inventoryAsync.when(...)
    ); //Close return Scaffold(...)
  }
}
