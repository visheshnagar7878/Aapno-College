// lib/services/auth_service.dart
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// Sign up with email + password and save user data
  Future<User?> signUp({
    required String email,
    required String password,
    required String name,
    required String college,
    required String department,
    String role = "student", // default role
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      User? user = result.user;

      if (user != null) {
        // Save user data to Firestore
        await _firestore.collection("users").doc(user.uid).set({
          "uid": user.uid,
          "email": email,
          "name": name,
          "college": college,
          "department": department,
          "role": role.toLowerCase(),
          "createdAt": FieldValue.serverTimestamp(),
        });
      }

      return user;
    } on FirebaseAuthException catch (e) {
      print("Auth Error: ${e.message}");
      rethrow;
    }
  }

  /// Login with email + password
  Future<User?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return result.user;
    } on FirebaseAuthException catch (e) {
      print("Login Error: ${e.message}");
      rethrow;
    }
  }

  /// Sign out user
  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Get user data from Firestore
  Future<DocumentSnapshot?> getUserData(String uid) async {
    try {
      final doc = await _firestore.collection("users").doc(uid).get();
      return doc.exists ? doc : null;
    } catch (e) {
      print("Get user data error: $e");
      return null;
    }
  }

  /// Stream for auth state (login/logout listener)
  Stream<User?> get userChanges {
    return _auth.authStateChanges();
  }
}
