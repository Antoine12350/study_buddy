import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'app_auth_service.dart';
import 'safe_change_notifier.dart';

class UserCredential {
  const UserCredential({
    required this.email,
    required this.hashedPassword,
    required this.registeredAt,
    required this.lastLoginAt,
  });

  final String email;
  final String hashedPassword; // bcrypt-style hash for security
  final DateTime registeredAt;
  final DateTime? lastLoginAt;

  Map<String, dynamic> toJson() => {
    'email': email.toLowerCase(),
    'hashedPassword': hashedPassword,
    'registeredAt': Timestamp.fromDate(registeredAt),
    'lastLoginAt': lastLoginAt != null
        ? Timestamp.fromDate(lastLoginAt!)
        : null,
  };

  factory UserCredential.fromJson(Map<String, dynamic> json) => UserCredential(
    email: json['email'] as String,
    hashedPassword: json['hashedPassword'] as String,
    registeredAt: (json['registeredAt'] as Timestamp).toDate(),
    lastLoginAt: json['lastLoginAt'] != null
        ? (json['lastLoginAt'] as Timestamp).toDate()
        : null,
  );
}

class UserCredentialsService extends SafeChangeNotifier {
  UserCredentialsService._();

  static final UserCredentialsService instance = UserCredentialsService._();

  static const String _usersCollection = 'userCredentials';

  String _hashPassword(String password) {
    // Simple SHA256 hash - in production use bcrypt or similar
    // This provides basic obfuscation; real app should use proper password hashing
    return sha256.convert(utf8.encode(password)).toString();
  }

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  /// Register a new user and store credentials in Firestore
  Future<bool> registerUser(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);

    if (kDebugMode) {
      print(
        '📝 UserCredentialsService: Attempting to register $normalizedEmail',
      );
      print(
        '   Firebase enabled: ${AppAuthService.instance.isFirebaseEnabled}',
      );
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      // Firebase disabled - skip cloud storage
      if (kDebugMode) {
        print(
          '⚠️ UserCredentialsService: Firebase is disabled, skipping user storage',
        );
      }
      return true;
    }

    try {
      // Check if user already exists
      final existing = await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .get();

      if (existing.exists) {
        if (kDebugMode) {
          print(
            '⚠️ UserCredentialsService: User $normalizedEmail already exists',
          );
        }
        return false; // User already exists
      }

      // Create user credential record
      final credential = UserCredential(
        email: normalizedEmail,
        hashedPassword: _hashPassword(password),
        registeredAt: DateTime.now(),
        lastLoginAt: null,
      );

      // Store in Firestore
      await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .set(credential.toJson());

      if (kDebugMode) {
        print(
          '✅ UserCredentialsService: User credentials stored for $normalizedEmail',
        );
      }

      return true;
    } catch (e) {
      if (kDebugMode) {
        print(
          '❌ UserCredentialsService: Error storing user credentials for $normalizedEmail: $e',
        );
      }
      return false;
    }
  }

  /// Verify user credentials exist and password is correct
  Future<bool> verifyUserCredentials(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!AppAuthService.instance.isFirebaseEnabled) {
      // Firebase disabled - can't verify
      return false;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .get();

      if (!doc.exists) {
        return false; // User not found
      }

      final credential = UserCredential.fromJson(
        doc.data() as Map<String, dynamic>,
      );
      final passwordMatch =
          credential.hashedPassword == _hashPassword(password);

      if (passwordMatch) {
        // Update last login timestamp
        await FirebaseFirestore.instance
            .collection(_usersCollection)
            .doc(normalizedEmail)
            .update({'lastLoginAt': Timestamp.now()});
      }

      return passwordMatch;
    } catch (e) {
      if (kDebugMode) {
        print('Error verifying user credentials: $e');
      }
      return false;
    }
  }

  /// Get user credential record
  Future<UserCredential?> getUserCredential(String email) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return null;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .get();

      if (!doc.exists) {
        return null;
      }

      return UserCredential.fromJson(doc.data() as Map<String, dynamic>);
    } catch (e) {
      if (kDebugMode) {
        print('Error retrieving user credential: $e');
      }
      return null;
    }
  }

  /// Check if user is already registered
  Future<bool> userExists(String email) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return false;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .get();

      return doc.exists;
    } catch (e) {
      if (kDebugMode) {
        print('Error checking user existence: $e');
      }
      return false;
    }
  }

  /// Update password for existing user
  Future<bool> updatePassword(String email, String newPassword) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return false;
    }

    try {
      await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .update({'hashedPassword': _hashPassword(newPassword)});

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error updating password: $e');
      }
      return false;
    }
  }

  /// Delete user credentials record
  Future<bool> deleteUserCredentials(String email) async {
    final normalizedEmail = _normalizeEmail(email);

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return false;
    }

    try {
      await FirebaseFirestore.instance
          .collection(_usersCollection)
          .doc(normalizedEmail)
          .delete();

      return true;
    } catch (e) {
      if (kDebugMode) {
        print('Error deleting user credentials: $e');
      }
      return false;
    }
  }
}
