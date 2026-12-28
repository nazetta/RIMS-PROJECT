import 'package:material_ui/material_ui.dart';

import '../core/auth_repository.dart';
import '../core/theme/app_theme.dart';
import 'registration_screen.dart';

class AccountScreen extends StatelessWidget {
  final bool isManagement;
  final AuthService authRepository;

  const AccountScreen({
    super.key,
    required this.isManagement,
    required this.authRepository,
  });

  @override
  Widget build(BuildContext context) {
    if (!isManagement) {
      return const Center(
        child: Text('You do not have permission to view Crew Accounts.'),
      );
    }

    return StreamBuilder(
      stream: authRepository.watchCrewAccounts(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Unable to load Crew Accounts.\n${snapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        final accounts = snapshot.data?.docs ?? [];

        final activeCount = accounts.where((doc) {
          return doc.data()['isActive'] == true;
        }).length;

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Administrator access',
                      style: TextStyle(color: Color(0xFF64748B), fontSize: 13),
                    ),
                    Text(
                      'Team access',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.navy,
                      ),
                    ),
                  ],
                ),
                Container(
                  decoration: BoxDecoration(
                    color: AppTheme.emerald,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: IconButton(
                    tooltip: 'Register Production Crew',
                    icon: const Icon(Icons.add, color: Colors.white),
                    onPressed: () async {
                      final registered = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => RegistrationScreen(
                            authRepository: authRepository,
                          ),
                        ),
                      );

                      if (!context.mounted) return;

                      if (registered == true) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Production Crew account registered successfully.',
                            ),
                          ),
                        );
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Active Crew Account Summary
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: const Color(0xFFF2F7FF),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFDCE8FF)),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.softBlueBg,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.group_rounded,
                      color: AppTheme.navy,
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '$activeCount',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                      const Text(
                        'Active crew accounts',
                        style: TextStyle(
                          color: Color(0xFF64748B),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            const Text(
              'Registered Crew',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.bold,
                color: AppTheme.navy,
              ),
            ),
            const SizedBox(height: 12),

            if (accounts.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Column(
                  children: [
                    Icon(
                      Icons.group_off_outlined,
                      size: 42,
                      color: Color(0xFF94A3B8),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'No Crew Accounts found.',
                      style: TextStyle(color: Color(0xFF64748B)),
                    ),
                    SizedBox(height: 4),
                    Text(
                      'Use the + button to register a Crew member.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Color(0xFF94A3B8), fontSize: 12),
                    ),
                  ],
                ),
              ),

            ...accounts.map((doc) {
              final data = doc.data();
              final name = (data['name'] as String?) ?? 'Unnamed Crew';
              final email = (data['email'] as String?) ?? '';
              final isActive = data['isActive'] == true;

              final initial = name.trim().isNotEmpty
                  ? name.trim()[0].toUpperCase()
                  : '?';

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppTheme.softBlueBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.navy,
                        ),
                      ),
                    ),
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
                          Text(
                            email,
                            style: const TextStyle(
                              color: Color(0xFF64748B),
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            isActive ? 'Active' : 'Disabled',
                            style: TextStyle(
                              color: isActive
                                  ? AppTheme.statusGood
                                  : AppTheme.statusDanger,
                              fontWeight: FontWeight.bold,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        );
      },
    );
  }
}
