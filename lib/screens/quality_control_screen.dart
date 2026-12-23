import 'package:material_ui/material_ui.dart';

import '../core/dummy_data.dart';
import '../core/theme/app_theme.dart';

class QualityControlScreen extends StatelessWidget {
  const QualityControlScreen({super.key});

  Color _badgeColor(String status) {
    if (status == 'Expired') return AppTheme.statusDanger;
    if (status == 'Expiring Soon') return AppTheme.statusWarning;
    if (status == 'Fresh') return AppTheme.statusGood;
    return Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    // Sort so items with fewest days left appear at the top (N/A at the bottom)
    final sortedItems = List.of(DummyData.inventoryItems)
      ..sort((a, b) {
        final daysA = a['daysLeft'] as int? ?? 9999;
        final daysB = b['daysLeft'] as int? ?? 9999;
        return daysA.compareTo(daysB);
      });

    return Scaffold(
      appBar: AppBar(title: const Text('Quality Control & Expiry')),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: sortedItems.length,
        itemBuilder: (context, index) {
          final item = sortedItems[index];
          final status = item['expiryStatus'] as String;
          final daysLeft = item['daysLeft'] as int?;

          final subtitleText = daysLeft == null
              ? 'Non-perishable / N/A'
              : daysLeft <= 0
              ? 'Expired'
              : '$daysLeft day(s) remaining';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              leading: Icon(
                Icons.verified_outlined,
                color: _badgeColor(status),
              ),
              title: Text(
                item['name'],
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text('${item['category']} • $subtitleText'),
              trailing: Chip(
                label: Text(
                  status,
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
                backgroundColor: _badgeColor(status),
              ),
            ),
          );
        },
      ),
    );
  }
}
