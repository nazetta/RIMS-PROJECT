import 'package:material_ui/material_ui.dart';

import '../core/dummy_data.dart';
import '../core/theme/app_theme.dart';
import 'low_stock_screen.dart';
import 'quality_control_screen.dart';

class DashboardScreen extends StatelessWidget {
  final bool isManagement;

  const DashboardScreen({super.key, this.isManagement = true});

  void _showCrewProfileModal(BuildContext context) {
    final phoneController = TextEditingController(text: '0113958967');
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        backgroundColor: Colors.white,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const CircleAvatar(
                    radius: 28,
                    backgroundColor: AppTheme.navy,
                    child: Text(
                      'KC',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B)),
                    onPressed: () => Navigator.pop(ctx),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Crew profile',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
              const SizedBox(height: 4),
              const Text(
                'Your account details and contact number.',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              const SizedBox(height: 16),
              _infoBox('NAME', 'Kitchen Crew'),
              const SizedBox(height: 12),
              _infoBox('USER ID', '8d9a2ee7-1a4a-4f56-8b86-52da4338d501'),
              const SizedBox(height: 16),
              const Text(
                'Phone Number',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 6),
              TextField(
                controller: phoneController,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 20),
              SizedBox(
                height: 48,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.emerald,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Phone number saved (UI Preview)'),
                      ),
                    );
                  },
                  child: const Text(
                    'Save Phone Number',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoBox(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: AppTheme.navy,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lowCount = DummyData.inventoryItems
        .where((i) => i['quantity'] < i['minStock'])
        .length;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Top Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isManagement)
                  const Text(
                    'Monday, 16 June',
                    style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                  ),
                Text(
                  isManagement ? 'Operations overview' : 'Kitchen overview',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.navy,
                  ),
                ),
              ],
            ),
            if (isManagement)
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.softGreenBg,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Admin',
                  style: TextStyle(
                    color: AppTheme.statusGood,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              )
            else
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.softGreenBg,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      children: [
                        Icon(Icons.circle, size: 8, color: AppTheme.emerald),
                        SizedBox(width: 5),
                        Text(
                          'Live',
                          style: TextStyle(
                            color: AppTheme.statusGood,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  GestureDetector(
                    onTap: () => _showCrewProfileModal(context),
                    child: const CircleAvatar(
                      radius: 22,
                      backgroundColor: AppTheme.navy,
                      child: Text(
                        'KC',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
        const SizedBox(height: 16),

        // 2x2 KPI Grid
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: 14,
          mainAxisSpacing: 14,
          childAspectRatio: 0.95,
          children: [
            _kpiCard(
              context,
              icon: Icons.inventory_2_rounded,
              iconBg: AppTheme.softBlueBg,
              iconColor: AppTheme.navy,
              value: '12',
              title: isManagement ? 'Total Batches' : 'Active Batches',
              subtitle: isManagement ? null : '3 due today',
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QualityControlScreen()),
              ),
            ),
            _kpiCard(
              context,
              icon: Icons.warning_rounded,
              iconBg: const Color(0xFFFEF3C7),
              iconColor: AppTheme.statusWarning,
              value: '$lowCount',
              title: 'Low Stock Items',
              subtitle: isManagement ? null : 'Needs attention',
              isHighlighted: isManagement,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const LowStockScreen()),
              ),
            ),
            _kpiCard(
              context,
              icon: Icons.bar_chart_rounded,
              iconBg: AppTheme.softGreenBg,
              iconColor: AppTheme.statusGood,
              value: '24',
              title: 'Received Today',
              subtitle: isManagement ? null : '+6 since noon',
            ),
            _kpiCard(
              context,
              icon: Icons.access_time_filled_rounded,
              iconBg: const Color(0xFFEDE9FE),
              iconColor: const Color(0xFF7C3AED),
              value: '3',
              title: 'Pending Logs',
              subtitle: isManagement ? null : 'Review required',
            ),
          ],
        ),
        const SizedBox(height: 18),

        // Bottom Section: Admin Recent Logs OR Crew Log a new batch
        if (isManagement)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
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
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF64748B),
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'Recent logs',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.navy,
                          ),
                        ),
                      ],
                    ),
                    TextButton(
                      onPressed: () {},
                      child: const Text(
                        'View all',
                        style: TextStyle(
                          color: AppTheme.statusGood,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                ...DummyData.recentLogs.map(
                  (log) => ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      Icons.circle,
                      size: 10,
                      color: log['isGreen']
                          ? AppTheme.emerald
                          : const Color(0xFF3B82F6),
                    ),
                    title: Text(
                      log['title'],
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.navy,
                        fontSize: 14,
                      ),
                    ),
                    subtitle: Text(
                      log['subtitle'],
                      style: const TextStyle(
                        color: Color(0xFF64748B),
                        fontSize: 12,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppTheme.softGreenBg,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.add_box_rounded,
                  color: AppTheme.statusGood,
                ),
              ),
              title: const Text(
                'Log a new batch',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppTheme.navy,
                ),
              ),
              subtitle: const Text(
                'Record ingredient usage',
                style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
              ),
              trailing: const Icon(Icons.chevron_right, color: AppTheme.navy),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const QualityControlScreen()),
              ),
            ),
          ),
      ],
    );
  }

  Widget _kpiCard(
    BuildContext context, {
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String value,
    required String title,
    String? subtitle,
    bool isHighlighted = false,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isHighlighted ? AppTheme.warningBg : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isHighlighted
                ? AppTheme.warningBorder
                : const Color(0xFFE2E8F0),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: iconColor, size: 22),
                ),
                if (!isManagement)
                  const CircleAvatar(
                    radius: 14,
                    backgroundColor: Color(0xFFF1F5F9),
                    child: Icon(
                      Icons.chevron_right,
                      size: 18,
                      color: AppTheme.navy,
                    ),
                  ),
              ],
            ),
            const Spacer(),
            Text(
              value,
              style: const TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
                color: Color(0xFF1E293B),
              ),
            ),
            if (subtitle != null)
              Text(
                subtitle,
                style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
              ),
          ],
        ),
      ),
    );
  }
}
