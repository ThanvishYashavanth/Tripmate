import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import 'package:tripmate/models/user_model.dart';

class AuthService {
  AuthService({FirebaseAuth? firebaseAuth, FirebaseFirestore? firestore})
    : _auth = firebaseAuth ?? FirebaseAuth.instance,
      _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  // Replace this with your actual Web OAuth Client ID from Google Cloud.
  static const String _googleServerClientId =
      '868666284113-6cuqeaf5r4vqn94evolsdalotn0t2odq.apps.googleusercontent.com';

  // Initialize Google Sign-In only once.
  static Future<void>? _googleSignInInitialization;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Register an email/password account as a customer.
  Future<UserCredential> register({
    required String email,
    required String password,
    String fullName = '',
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    final credential = await _auth.createUserWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Account creation failed. Please try again.');
    }

    final profile = UserModel(
      uid: user.uid,
      fullName: fullName.trim(),
      email: user.email ?? normalizedEmail,
      createdAt: DateTime.now(),
      role: UserRole.customer,
    );

    try {
      await _firestore.collection('users').doc(user.uid).set(profile.toMap());
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }

    return credential;
  }

  // Sign in with email and password.
  Future<UserCredential> signIn({
    required String email,
    required String password,
  }) async {
    final normalizedEmail = email.trim().toLowerCase();

    return _auth.signInWithEmailAndPassword(
      email: normalizedEmail,
      password: password,
    );
  }

  // Sign in with Google.
  // Web uses Firebase's popup; Android and other native platforms
  // use the Google Sign-In SDK.
  Future<UserCredential> signInWithGoogle() async {
    UserCredential credential;

    if (kIsWeb) {
      final provider = GoogleAuthProvider();

      credential = await _auth.signInWithPopup(provider);
    } else {
      _googleSignInInitialization ??= GoogleSignIn.instance.initialize(
        serverClientId: _googleServerClientId,
      );

      await _googleSignInInitialization!;

      final googleUser = await GoogleSignIn.instance.authenticate();
      final googleAuthentication = googleUser.authentication;

      final idToken = googleAuthentication.idToken;

      if (idToken == null || idToken.isEmpty) {
        throw Exception(
          'Google did not return an ID token. '
          'Check your Firebase and Google OAuth configuration.',
        );
      }

      final oauthCredential = GoogleAuthProvider.credential(idToken: idToken);

      credential = await _auth.signInWithCredential(oauthCredential);
    }

    final user = credential.user;

    if (user == null) {
      throw Exception('Google sign-in failed. Please try again.');
    }

    try {
      await _createProfileIfMissing(user);
    } catch (_) {
      await _auth.signOut();
      rethrow;
    }

    return credential;
  }

  // Create a profile only when one does not already exist.
  // Existing roles and profile information are preserved.
  Future<void> _createProfileIfMissing(User user) async {
    final profileReference = _firestore.collection('users').doc(user.uid);

    final profileSnapshot = await profileReference.get();

    if (profileSnapshot.exists) {
      return;
    }

    final profile = UserModel(
      uid: user.uid,
      fullName: user.displayName ?? '',
      email: user.email ?? '',
      createdAt: DateTime.now(),
      photoUrl: user.photoURL ?? '',
      role: UserRole.customer,
    );

    await profileReference.set(profile.toMap());
  }

  // Load the currently signed-in user's profile.
  Future<UserModel?> getCurrentUserProfile() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    final profileSnapshot = await _firestore
        .collection('users')
        .doc(user.uid)
        .get();

    if (!profileSnapshot.exists) {
      return null;
    }

    final data = profileSnapshot.data();

    if (data == null) {
      return null;
    }

    return UserModel.fromMap(data, profileSnapshot.id);
  }

  // Send a password reset email.
  Future<void> sendPasswordResetEmail({required String email}) async {
    final normalizedEmail = email.trim().toLowerCase();

    await _auth.sendPasswordResetEmail(email: normalizedEmail);
  }

  // Sign out the current Firebase user.
  Future<void> signOut() async {
    await _auth.signOut();
  }
}
