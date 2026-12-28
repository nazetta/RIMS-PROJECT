import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/inventory_repository.dart';
import '../core/theme/app_theme.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);
    final movementsAsync = ref.watch(recentMovementsProvider);

    final items = inventoryAsync.value ?? [];
    final totalBatches = items.length;
    final lowCount = items
        .where(
          (i) =>
              ((i['quantity'] as num?)?.toDouble() ?? 0.0) <
              ((i['minStock'] as num?)?.toDouble() ?? 0.0),
        )
        .length;

    // Build a lookup map: { itemId: itemName } so existing and new logs show names
    final itemNamesById = <String, String>{
      for (final item in items)
        if (item['id'] != null)
          item['id'].toString(): item['name']?.toString() ?? 'Unknown Item',
    };

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Operations Overview Header + Admin Pill
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Operations overview',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: AppTheme.navy,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFE6F4EA),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Admin',
                style: TextStyle(
                  color: AppTheme.emerald,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // 2x2 KPI Cards Grid
        Row(
          children: [
            Expanded(
              child: _KpiCard(
                value: '$totalBatches',
                label: 'Total Batches',
                icon: Icons.inventory_2_rounded,
                iconBgColor: const Color(0xFFE8EEF9),
                iconColor: AppTheme.navy,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _KpiCard(
                value: '$lowCount',
                label: 'Low Stock Items',
                icon: Icons.warning_rounded,
                iconBgColor: const Color(0xFFFAF1C7),
                iconColor: const Color(0xFFC27803),
                cardBgColor: const Color(0xFFFFFAF0),
                borderColor: const Color(0xFFF3D5A5),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        const Row(
          children: [
            Expanded(
              child: _KpiCard(
                value: '24',
                label: 'Received Today',
                icon: Icons.bar_chart_rounded,
                iconBgColor: Color(0xFFE2F5E9),
                iconColor: Color(0xFF2E7D32),
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _KpiCard(
                value: '3',
                label: 'Pending Logs',
                icon: Icons.access_time_filled_rounded,
                iconBgColor: Color(0xFFF1E8FD),
                iconColor: Color(0xFF7C3AED),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Recent Logs Card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CREW ACTIVITY',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF64748B),
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Recent logs',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: () {
                      // Optional: navigate to full logs screen
                    },
                    child: const Text(
                      'View all',
                      style: TextStyle(
                        color: AppTheme.emerald,
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
              const Divider(height: 24, color: Color(0xFFE2E8F0)),

              movementsAsync.when(
                loading: () => const Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: Center(child: CircularProgressIndicator()),
                ),
                error: (err, _) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    'Error loading logs: $err',
                    style: const TextStyle(color: AppTheme.statusDanger),
                  ),
                ),
                data: (logs) {
                  if (logs.isEmpty) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(
                        child: Text(
                          'No recent activity logs yet.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    );
                  }

                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: logs.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 16),
                    itemBuilder: (context, index) {
                      final log = logs[index];
                      final reason =
                          log['reason']?.toString() ?? 'Stock update';
                      final newQty =
                          (log['newQuantity'] as num?)?.toDouble() ?? 0.0;
                      final updatedBy =
                          log['updatedBy']?.toString() ?? 'Unknown';
                      final itemId = log['itemId']?.toString() ?? '';

                      // Prefer itemName saved on the log, otherwise look it up from inventory
                      final logItemName = log['itemName']?.toString();
                      final displayName =
                          (logItemName != null && logItemName.isNotEmpty)
                          ? logItemName
                          : (itemNamesById[itemId] ?? 'Deleted Item');

                      final isAdd =
                          reason.toLowerCase().contains('add') ||
                          reason.toLowerCase().contains('restock');
                      final dotColor = isAdd
                          ? AppTheme.emerald
                          : const Color(0xFF6488EA);

                      return Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Container(
                            width: 10,
                            height: 10,
                            decoration: BoxDecoration(
                              color: dotColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '$reason — New qty: $newQty',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.navy,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'By $updatedBy • Item: $displayName',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    color: Color(0xFF64748B),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _KpiCard extends StatelessWidget {
  final String value;
  final String label;
  final IconData icon;
  final Color iconBgColor;
  final Color iconColor;
  final Color cardBgColor;
  final Color borderColor;

  const _KpiCard({
    required this.value,
    required this.label,
    required this.icon,
    required this.iconBgColor,
    required this.iconColor,
    this.cardBgColor = Colors.white,
    this.borderColor = const Color(0xFFE2E8F0),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 170,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBgColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconBgColor,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                value,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.navy,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
