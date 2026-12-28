import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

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

  Future<AppUser> signIn({required String email, required String password});

  Future<void> signOut();

  Future<void> registerProductionCrew({
    required String name,
    required String email,
    required String temporaryPassword,
  });

  Stream<QuerySnapshot<Map<String, dynamic>>> watchCrewAccounts();
}

/// Firebase authentication and user-profile boundary for the RIMS UI.
class AuthRepository implements AuthService {
  AuthRepository({FirebaseAuth? auth, FirebaseFirestore? firestore})
    : _auth = auth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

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
      if (error.code == 'unavailable' ||
          error.code == 'network-request-failed') {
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

  /// Creates a Crew account through a secondary Firebase Auth instance,
  /// preserving the active Management session. The Crew profile is written
  /// to Firestore using the primary Management session.

  @override
  Future<void> registerProductionCrew({
    required String name,
    required String email,
    required String temporaryPassword,
  }) async {
    final admin = _auth.currentUser;

    if (admin == null) {
      throw const AuthRepositoryException(
        'Your session has expired. Please log in again.',
      );
    }

    // Verify the current user before creating another account.
    final adminProfile = await _firestore
        .collection('users')
        .doc(admin.uid)
        .get();

    if (!adminProfile.exists ||
        adminProfile.data()?['role'] != 'management' ||
        adminProfile.data()?['isActive'] != true) {
      throw const AuthRepositoryException(
        'Only active Management users can register Production Crew.',
      );
    }

    FirebaseAuth? secondaryAuth;
    User? createdUser;
    bool profileCreated = false;

    try {
      // Reuse the secondary Firebase app if it already exists.
      final existingApps = Firebase.apps
          .where((app) => app.name == 'crew-registration')
          .toList();

      final secondaryApp = existingApps.isNotEmpty
          ? existingApps.first
          : await Firebase.initializeApp(
              name: 'crew-registration',
              options: Firebase.app().options,
            );

      // This instance has an independent authentication session.
      secondaryAuth = FirebaseAuth.instanceFor(app: secondaryApp);

      await secondaryAuth.signOut();

      // Create the Crew login without changing the Management session.
      final credential = await secondaryAuth.createUserWithEmailAndPassword(
        email: email.trim().toLowerCase(),
        password: temporaryPassword,
      );

      createdUser = credential.user;

      if (createdUser == null) {
        throw const AuthRepositoryException(
          'Unable to create the Crew account. Please try again.',
        );
      }

      // Save the Crew profile using the primary Firestore session.
      await _firestore.collection('users').doc(createdUser.uid).set({
        'uid': createdUser.uid,
        'name': name.trim(),
        'email': email.trim().toLowerCase(),
        'role': 'production_crew',
        'isActive': true,
        'createdAt': FieldValue.serverTimestamp(),
        'createdBy': admin.uid,
      });

      profileCreated = true;
    } catch (error) {
      // Roll back the Authentication account if profile creation failed.
      if (createdUser != null && !profileCreated) {
        try {
          await createdUser.delete();
        } catch (_) {
          throw const AuthRepositoryException(
            'The Crew login may have been created, but its Firestore profile '
            'could not be saved or the login could not be rolled back. '
            'Check Firebase Authentication before retrying.',
          );
        }
      }

      if (error is AuthRepositoryException) {
        rethrow;
      }

      if (error is FirebaseAuthException) {
        throw AuthRepositoryException(_registrationAuthErrorMessage(error));
      }

      if (error is FirebaseException) {
        throw AuthRepositoryException(
          _registrationFirestoreErrorMessage(error),
        );
      }

      throw const AuthRepositoryException(
        'Crew registration failed. Please try again.',
      );
    } finally {
      // Sign out only the secondary instance.
      // The Management account remains signed in on the primary instance.
      if (secondaryAuth != null) {
        try {
          await secondaryAuth.signOut();
        } catch (_) {
          // Cleanup failure must not replace the registration result.
        }
      }
    }
  }

  @override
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

  String _registrationAuthErrorMessage(FirebaseAuthException error) {
    switch (error.code) {
      case 'email-already-in-use':
        return 'This email address is already registered.';
      case 'invalid-email':
        return 'Please enter a valid email address.';
      case 'weak-password':
        return 'The password is too weak. Use at least 8 characters.';
      case 'network-request-failed':
        return 'Network connection failed. Please try again.';
      case 'operation-not-allowed':
        return 'Email and password registration is disabled in Firebase.';
      default:
        return 'Unable to create Crew login: ${error.message ?? error.code}';
    }
  }

  String _registrationFirestoreErrorMessage(FirebaseException error) {
    switch (error.code) {
      case 'permission-denied':
        return 'Permission denied. Only active Management users can '
            'register Production Crew.';
      case 'unavailable':
        return 'Firestore is unavailable. Check your internet connection.';
      case 'network-request-failed':
        return 'Network connection failed. Please try again.';
      default:
        return 'Unable to save Crew profile: ${error.message ?? error.code}';
    }
  }
}
