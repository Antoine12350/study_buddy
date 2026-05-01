import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

import 'app_auth_service.dart';
import 'safe_change_notifier.dart';

class UserProfile {
  const UserProfile({
    required this.name,
    required this.school,
    required this.subjects,
    this.profilePictureUrl,
  });

  final String name;
  final String school;
  final List<String> subjects;
  final String? profilePictureUrl;
}

class UserProfileService extends SafeChangeNotifier {
  UserProfileService._();

  static final UserProfileService instance = UserProfileService._();

  static const String _storagePrefix = 'profile_';
  SharedPreferences? _prefs;

  static const Map<String, UserProfile> _seedProfiles = {
    // Keep demo account complete so existing flows continue to work.
    'demo@studybuddy.com': UserProfile(
      name: 'demo',
      school: 'StudyBuddy Campus',
      subjects: <String>['General'],
    ),
    'admin@studybuddy.com': UserProfile(
      name: 'System Admin',
      school: 'StudyBuddy Admin',
      subjects: <String>['Admin', 'Monitoring'],
    ),
  };

  final Map<String, UserProfile> _profilesByEmail =
      Map<String, UserProfile>.from(_seedProfiles);
  final Set<String> _loadingEmails = <String>{};

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  /// Initialize service and load persisted profiles
  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _loadPersistedProfiles();
    } catch (_) {
      // If SharedPreferences fails, continue with in-memory storage
    }
  }

  /// Load all persisted profiles from local storage
  Future<void> _loadPersistedProfiles() async {
    if (_prefs == null) return;

    try {
      final keys = _prefs!.getKeys();
      for (final key in keys) {
        if (key.startsWith(_storagePrefix)) {
          final email = key.replaceFirst(_storagePrefix, '');
          final profileJson = _prefs!.getString(key);
          if (profileJson != null && profileJson.isNotEmpty) {
            try {
              final decoded = jsonDecode(profileJson) as Map<String, dynamic>;
              _profilesByEmail[email] = _profileFromData(decoded);
            } catch (_) {
              // Skip malformed profiles
            }
          }
        }
      }
    } catch (_) {
      // If loading fails, continue with seed profiles
    }
  }

  /// Persist a profile to local storage
  Future<void> _persistProfile(
    String normalizedEmail,
    UserProfile profile,
  ) async {
    if (_prefs == null) return;

    try {
      final profileData = {
        'name': profile.name,
        'school': profile.school,
        'subjects': profile.subjects,
        'profilePictureUrl': profile.profilePictureUrl,
      };
      await _prefs!.setString(
        '$_storagePrefix$normalizedEmail',
        jsonEncode(profileData),
      );
    } catch (_) {
      // If persistence fails, keep in-memory profile
    }
  }

  UserProfile _profileFromData(Map<String, dynamic> data) {
    final rawSubjects = data['subjects'];
    final subjects = rawSubjects is List
        ? rawSubjects
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    return UserProfile(
      name: (data['name'] as String? ?? '').trim(),
      school: (data['school'] as String? ?? '').trim(),
      subjects: subjects,
      profilePictureUrl: data['profilePictureUrl'] as String?,
    );
  }

  bool hasProfile(String email) {
    final normalizedEmail = _normalizeEmail(email);
    return _profilesByEmail.containsKey(normalizedEmail);
  }

  UserProfile? getProfile(String email) {
    final normalizedEmail = _normalizeEmail(email);
    return _profilesByEmail[normalizedEmail];
  }

  Future<void> ensureProfileLoaded(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (_profilesByEmail.containsKey(normalizedEmail)) {
      return;
    }

    // Try to load from local storage first (works offline)
    if (_prefs != null) {
      try {
        final profileJson = _prefs!.getString(
          '$_storagePrefix$normalizedEmail',
        );
        if (profileJson != null && profileJson.isNotEmpty) {
          final decoded = jsonDecode(profileJson) as Map<String, dynamic>;
          _profilesByEmail[normalizedEmail] = _profileFromData(decoded);
          notifyListeners();
          return;
        }
      } catch (_) {
        // Fall through to Firestore attempt
      }
    }

    // Then try Firebase
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    if (_loadingEmails.contains(normalizedEmail)) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    _loadingEmails.add(normalizedEmail);
    try {
      final doc = await FirebaseFirestore.instance
          .collection('profiles')
          .doc(user.uid)
          .get();
      if (!doc.exists || doc.data() == null) {
        return;
      }

      final profile = _profileFromData(doc.data()!);
      _profilesByEmail[normalizedEmail] = profile;
      await _persistProfile(normalizedEmail, profile);
      notifyListeners();
    } catch (_) {
      // Keep fallback behavior when backend is unavailable.
    } finally {
      _loadingEmails.remove(normalizedEmail);
    }
  }

  Future<bool> saveProfile({
    required String email,
    required String name,
    required String school,
    required List<String> subjects,
    String? profilePictureUrl,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedSubjects = subjects
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final profile = UserProfile(
      name: name.trim(),
      school: school.trim(),
      subjects: normalizedSubjects,
      profilePictureUrl: profilePictureUrl,
    );
    _profilesByEmail[normalizedEmail] = profile;

    // Always persist to local storage first (works offline)
    await _persistProfile(normalizedEmail, profile);

    // Then try Firebase
    if (AppAuthService.instance.isFirebaseEnabled) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          await user.updateDisplayName(profile.name);

          await FirebaseFirestore.instance
              .collection('profiles')
              .doc(user.uid)
              .set({
                'email': normalizedEmail,
                'name': profile.name,
                'school': profile.school,
                'subjects': profile.subjects,
                'profilePictureUrl': profilePictureUrl,
                'updatedAt': FieldValue.serverTimestamp(),
              });
        } catch (_) {
          // Local cache remains available even if remote write fails.
          notifyListeners();
          return false;
        }
      }
    }

    notifyListeners();
    return true;
  }

  Future<bool> updateProfilePictureUrl({
    required String email,
    required String pictureUrl,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final profile = _profilesByEmail[normalizedEmail];

    if (profile == null) {
      return false;
    }

    return saveProfile(
      email: email,
      name: profile.name,
      school: profile.school,
      subjects: profile.subjects,
      profilePictureUrl: pictureUrl,
    );
  }

  @visibleForTesting
  Future<void> resetForTesting() async {
    _profilesByEmail
      ..clear()
      ..addAll(_seedProfiles);
    _loadingEmails.clear();

    // Clear persisted profiles
    if (_prefs != null) {
      try {
        final keys = _prefs!.getKeys();
        for (final key in keys) {
          if (key.startsWith(_storagePrefix)) {
            await _prefs!.remove(key);
          }
        }
      } catch (_) {
        // Ignore errors during test reset
      }
    }

    notifyListeners();
  }
}
