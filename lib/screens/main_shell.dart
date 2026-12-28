import 'package:material_ui/material_ui.dart';

import 'account_screen.dart';
import 'ai_scanner_screen.dart';
import 'dashboard_screen.dart';
import 'inventory_list_screen.dart';
import '../core/auth_repository.dart';
import 'quality_control_screen.dart';

class MainShell extends StatefulWidget {
  final bool isManagement;
  final AuthService authRepository;

  const MainShell({
    super.key,
    required this.isManagement,
    required this.authRepository,
  });

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _selectedIndex = 0;

  String _getTitle() {
    if (widget.isManagement) {
      switch (_selectedIndex) {
        case 0:
          return 'Admin Dashboard';
        case 1:
          return 'Stock';
        case 2:
          return 'Crew Accounts';
        case 3:
          return 'Batch';
        case 4:
          return 'AI Receipt Scanner';
        default:
          return 'RIMS';
      }
    } else {
      return _selectedIndex == 0 ? 'Dashboard' : 'Ingredient Stock';
    }
  }

  @override
  Widget build(BuildContext context) {
    final screens = widget.isManagement
        ? [
            const DashboardScreen(),
            const InventoryListScreen(isManagement: true),
            AccountScreen(
              isManagement: true,
              authRepository: widget.authRepository,
            ),
            const QualityControlScreen(),
            const AiScannerScreen(),
          ]
        : [
            const DashboardScreen(),
            const InventoryListScreen(isManagement: false),
          ];

    final navItems = widget.isManagement
        ? const [
            NavigationDestination(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Stock',
            ),
            NavigationDestination(
              icon: Icon(Icons.group_rounded),
              label: 'Accounts',
            ),
            NavigationDestination(
              icon: Icon(Icons.add_box_outlined),
              label: 'Batch',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              label: 'Scan',
            ),
          ]
        : const [
            NavigationDestination(
              icon: Icon(Icons.home_rounded),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_rounded),
              label: 'Stock',
            ),
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(_getTitle()),
        actions: _selectedIndex == 0
            ? [
                IconButton(
                  tooltip: 'Logout',
                  icon: const Icon(Icons.logout_rounded),
                  onPressed: () async {
                    try {
                      await widget.authRepository.signOut();
                    } catch (e) {
                      if (!context.mounted) return;

                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Unable to log out. Please try again.'),
                        ),
                      );
                    }
                  },
                ),
              ]
            : null,
      ),
      body: screens[_selectedIndex],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) =>
            setState(() => _selectedIndex = index),
        destinations: navItems,
      ),
    );
  }
}
