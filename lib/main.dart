import 'package:material_ui/material_ui.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';
import 'core/theme/app_theme.dart';
import 'screens/login_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  final db = FirebaseDatabase.instanceFor(
    app: Firebase.app(),
    databaseURL: 'https://rims-project-teamaacgk-default-rtdb.asia-southeast1.firebasedatabase.app',
  );
  // (Replace the databaseURL above with your exact full URL from the Firebase Console)

  runApp(const RimsApp());
}

class RimsApp extends StatelessWidget {
  const RimsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'RIMS',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
    );
  }
}
