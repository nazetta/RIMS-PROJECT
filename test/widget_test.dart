import 'package:flutter_test/flutter_test.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:rims_project/main.dart';
import 'package:rims_project/core/auth_repository.dart';

class FakeAuthRepository implements AuthService {
  const FakeAuthRepository();
  @override
  Stream<User?> get authStateChanges => Stream<User?>.value(null);

  @override
  Future<AppUser> getUserProfile(String uid) async {
    throw UnimplementedError();
  }

  @override
  Future<void> signOut() async {}

  @override
Future<AppUser> signIn({
  required String email,
  required String password,
}) async {
  throw UnimplementedError();
}
}

void main() {
  testWidgets('RIMS app loads Login screen', (WidgetTester tester) async {
    await tester.pumpWidget(
  const RimsApp(authRepository: FakeAuthRepository()),
);

    await tester.pumpAndSettle();

    expect(find.text('Log In'), findsOneWidget);
  });
}