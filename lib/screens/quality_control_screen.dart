import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/inventory_repository.dart';
import '../core/theme/app_theme.dart';

class QualityControlScreen extends ConsumerStatefulWidget {
  const QualityControlScreen({super.key});

  @override
  ConsumerState<QualityControlScreen> createState() =>
      _QualityControlScreenState();
}

class _QualityControlScreenState extends ConsumerState<QualityControlScreen> {
  String _selectedFilter = 'All';

  final List<String> _filters = const [
    'All',
    'Fresh',
    'Expiring Soon',
    'Expired',
    'N/A',
    'Not Applicable',
  ];

  @override
  Widget build(BuildContext context) {
    final inventoryAsync = ref.watch(inventoryStreamProvider);

    return inventoryAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error loading inventory: $err')),
      data: (items) {
        if (items.isEmpty) {
          return const Center(
            child: Text(
              'No inventory items found.',
              style: TextStyle(color: Color(0xFF64748B)),
            ),
          );
        }

        // Sort items so the fewest daysLeft appear at the top (null/N/A at the bottom)
        final sortedItems = List<Map<String, dynamic>>.from(items);
        sortedItems.sort((a, b) {
          final aDays = (a['daysLeft'] as num?)?.toInt();
          final bDays = (b['daysLeft'] as num?)?.toInt();
          if (aDays == null && bDays == null) return 0;
          if (aDays == null) return 1;
          if (bDays == null) return -1;
          return aDays.compareTo(bDays);
        });

        // Apply selected expiryStatus filter
        final filteredItems = _selectedFilter == 'All'
            ? sortedItems
            : sortedItems.where((item) {
                final status = item['expiryStatus']?.toString() ?? 'N/A';
                return status == _selectedFilter;
              }).toList();

        return Column(
          children: [
            // Horizontal Filter Chips Row
            SizedBox(
              height: 54,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                itemCount: _filters.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  final filter = _filters[index];
                  final isSelected = _selectedFilter == filter;
                  return ChoiceChip(
                    label: Text(
                      filter,
                      style: TextStyle(
                        color: isSelected ? Colors.white : AppTheme.navy,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.w500,
                        fontSize: 13,
                      ),
                    ),
                    selected: isSelected,
                    selectedColor: AppTheme.navy,
                    backgroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                      side: BorderSide(
                        color: isSelected
                            ? AppTheme.navy
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    onSelected: (_) {
                      setState(() => _selectedFilter = filter);
                    },
                  );
                },
              ),
            ),

            // Filtered Inventory List
            Expanded(
              child: filteredItems.isEmpty
                  ? Center(
                      child: Text(
                        'No items with status "$_selectedFilter".',
                        style: const TextStyle(color: Color(0xFF64748B)),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                      itemCount: filteredItems.length,
                      itemBuilder: (context, index) {
                        final item = filteredItems[index];
                        final name =
                            item['name']?.toString() ?? 'Unnamed Item';
                        final category =
                            item['category']?.toString() ?? 'General';
                        final status =
                            item['expiryStatus']?.toString() ?? 'N/A';
                        final daysLeft = (item['daysLeft'] as num?)?.toInt();

                        // Determine badge color and icon based on expiry status
                        Color badgeColor;
                        IconData statusIcon;
                        switch (status) {
                          case 'Fresh':
                            badgeColor = AppTheme.statusGood;
                            statusIcon = Icons.verified_outlined;
                            break;
                          case 'Expiring Soon':
                            badgeColor = const Color(0xFFC27803);
                            statusIcon = Icons.verified_outlined;
                            break;
                          case 'Expired':
                            badgeColor = AppTheme.statusDanger;
                            statusIcon = Icons.error_outline;
                            break;
                          default:
                            badgeColor = const Color(0xFF9E9E9E);
                            statusIcon = Icons.verified_outlined;
                        }

                        final subtitleText = daysLeft != null
                            ? '$category • $daysLeft day(s) remaining'
                            : '$category • Non-perishable / N/A';

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(color: const Color(0xFFE2E8F0)),
                          ),
                          child: Row(
                            children: [
                              Icon(statusIcon, color: badgeColor, size: 28),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      name,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 15,
                                        color: AppTheme.navy,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      subtitleText,
                                      style: const TextStyle(
                                        color: Color(0xFF64748B),
                                        fontSize: 13,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 14,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeColor,
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(
                                  status,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 12,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}