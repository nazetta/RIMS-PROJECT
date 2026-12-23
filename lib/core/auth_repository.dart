import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

/// Application role values stored in users/{uid}.role.
enum UserRole { management, productionCrew }

class AppUser {
  const AppUser({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.isActive,
  });

  final String uid;
  final String name;
  final String email;
  final UserRole role;
  final bool isActive;

  bool get isManagement => role == UserRole.management;
  bool get isProductionCrew => role == UserRole.productionCrew;

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    final roleValue = data['role'] as String?;
    final role = switch (roleValue) {
      'management' => UserRole.management,
      'production_crew' => UserRole.productionCrew,
      _ => throw const AuthRepositoryException(
          'Your account has an invalid role. Please contact your manager.',
        ),
    };

    return AppUser(
      uid: uid,
      name: (data['name'] as String?)?.trim().isNotEmpty == true
          ? (data['name'] as String).trim()
          : 'RIMS User',
      email: (data['email'] as String?) ?? '',
      role: role,
      isActive: data['isActive'] == true,
    );
  }
}

class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// Firebase authentication and user-profile boundary for the RIMS UI.
/// Authentication interface used by the application UI.
/// This allows widget tests to use a fake repository without Firebase.
abstract class AuthService {
  Stream<User?> get authStateChanges;

  Future<AppUser> getUserProfile(String uid);

  Future<AppUser> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Firebase authentication and user-profile boundary for the RIMS UI.
class AuthRepository implements AuthService {
  AuthRepository({
    FirebaseAuth? auth,
    FirebaseFirestore? firestore,
    FirebaseFunctions? functions,
  })  : _auth = auth ?? FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance,
        _functions = functions ??
            FirebaseFunctions.instanceFor(region: 'asia-southeast1');

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;
  final FirebaseFunctions _functions;
  @override
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  User? get currentFirebaseUser => _auth.currentUser;
  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _auth.signInWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: password,
      );
      final firebaseUser = credential.user;
      if (firebaseUser == null) {
        throw const AuthRepositoryException(
          'Unable to complete sign-in. Please try again.',
        );
      }

      final appUser = await getUserProfile(firebaseUser.uid);
      if (!appUser.isActive) {
        await _auth.signOut();
        throw const AuthRepositoryException(
          'Your account has been disabled. Please contact your manager.',
        );
      }
      return appUser;
    } on FirebaseAuthException catch (error) {
      throw AuthRepositoryException(_authErrorMessage(error));
    } on FirebaseException catch (error) {
      if (error.code == 'unavailable' || error.code == 'network-request-failed') {
        throw const AuthRepositoryException(
          'No internet connection. Please connect to Wi-Fi or mobile data to log in.',
        );
      }
      rethrow;
    }
  }
@override
  Future<AppUser> getUserProfile(String uid) async {
    final snapshot = await _firestore.collection('users').doc(uid).get();
    if (!snapshot.exists || snapshot.data() == null) {
      await _auth.signOut();
      throw const AuthRepositoryException(
        'Your user profile could not be found. Please contact your manager.',
      );
    }
    return AppUser.fromMap(uid, snapshot.data()!);
  }

  /// Calls the trusted server function. The caller's session is not changed:
  /// account creation is performed with the Firebase Admin SDK on the server.
  Future<void> registerProductionCrew({
    required String name,
    required String email,
    required String temporaryPassword,
  }) async {
    try {
      final callable = _functions.httpsCallable('createProductionCrew');
      await callable.call(<String, dynamic>{
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'password': temporaryPassword,
      });
    } on FirebaseFunctionsException catch (error) {
      throw AuthRepositoryException(_functionErrorMessage(error));
    }
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCrewAccounts() {
    return _firestore
        .collection('users')
        .where('role', isEqualTo: 'production_crew')
        .orderBy('createdAt', descending: true)
        .snapshots();
  }
@override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  String _authErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'user-disabled':
        return 'This account has been disabled. Please contact your manager.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Invalid email or password. Please try again.';
      case 'network-request-failed':
        return 'No internet connection. Please connect to Wi-Fi or mobile data to log in.';
      case 'too-many-requests':
        return 'Too many attempts. Please wait and try again.';
      default:
        return 'Unable to log in at the moment. Please try again.';
    }
  }

  String _functionErrorMessage(FirebaseFunctionsException error) {
    switch (error.code) {
      case 'already-exists':
        return 'Email already in use.';
      case 'permission-denied':
        return 'Only active Management users can register Production Crew.';
      case 'invalid-argument':
        return error.message ?? 'Please check the registration details.';
      case 'unauthenticated':
        return 'Your session has expired. Please log in again.';
      case 'unavailable':
      case 'deadline-exceeded':
        return 'Unable to reach the server. Check your internet connection and try again.';
      default:
        return 'Crew registration failed. Please try again.';
    }
  }
}
