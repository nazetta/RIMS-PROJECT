
import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/auth_repository.dart';
import 'core/theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/login_screen.dart';
import 'screens/main_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(
    const ProviderScope(
      child: RimsApp(),
    ),
  );
}

class RimsApp extends StatelessWidget {
  const RimsApp({
    super.key,
    this.authRepository,
  });

  final AuthService? authRepository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RIMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: AuthGate(authRepository: authRepository),
    );
  }
}

class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    this.authRepository,
  });

  final AuthService? authRepository;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final AuthService _repository =
      widget.authRepository ?? AuthRepository();

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: _repository.authStateChanges,
      builder: (context, authSnapshot) {
        if (authSnapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final firebaseUser = authSnapshot.data;

        if (firebaseUser == null) {
          return LoginScreen(authRepository: _repository);
        }

        return FutureBuilder<AppUser>(
          future: _repository.getUserProfile(firebaseUser.uid),
          builder: (context, profileSnapshot) {
            if (profileSnapshot.connectionState ==
                ConnectionState.waiting) {
              return const Scaffold(
                body: Center(child: CircularProgressIndicator()),
              );
            }

            if (profileSnapshot.hasError || !profileSnapshot.hasData) {
              return _buildAccessError();
            }

            final appUser = profileSnapshot.data!;

            if (!appUser.isActive) {
              return _buildAccessError(
                message: 'Your account is inactive. Please contact management.',
              );
            }

            return MainShell(
  isManagement: appUser.isManagement,
  authRepository: _repository,
);
          },
        );
      },
    );
  }

  Widget _buildAccessError({
    String message = 'Unable to load your account. Please sign in again.',
  }) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                message,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => _repository.signOut(),
                child: const Text('Return to Login'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
