// lib/models/user_model.dart
import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String name;
  final String email;
  final String role; // student, moderator, authority
  final String college;
  final DateTime? createdAt; // ✅ make nullable (serverTimestamp may be null right after write)
  final String profilePicture;

  UserModel({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
    required this.college,
    required this.createdAt,
    this.profilePicture = '',
  });

  // Create UserModel from Firestore document
  factory UserModel.fromDoc(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>? ?? {};

    return UserModel(
      uid: data['uid'] ?? '',
      name: data['name'] ?? '',
      email: data['email'] ?? '',
      role: data['role'] ?? 'student',
      college: data['college'] ?? '',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(), // ✅ now nullable
      profilePicture: data['profilePicture'] ?? '',
    );
  }

  // Convert UserModel to Map for Firestore
  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
      'college': college,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(), // ✅ ensures serverTimestamp if missing
      'profilePicture': profilePicture,
    };
  }

  // Role checkers
  bool get isAuthority => role.toLowerCase() == 'authority';
  bool get isStudent => role.toLowerCase() == 'student';
  bool get isModerator => role.toLowerCase() == 'moderator';

  // Copy with method for updates
  UserModel copyWith({
    String? name,
    String? profilePicture,
    String? college,
  }) {
    return UserModel(
      uid: uid,
      name: name ?? this.name,
      email: email,
      role: role,
      college: college ?? this.college,
      createdAt: createdAt,
      profilePicture: profilePicture ?? this.profilePicture,
    );
  }
}
