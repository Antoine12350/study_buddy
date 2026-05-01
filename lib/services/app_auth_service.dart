import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';

import '../firebase_options.dart';
import 'fake_auth_service.dart';
import 'activity_logger_service.dart';
import 'file_service.dart';
import 'user_credentials_service.dart';
import 'safe_change_notifier.dart';

class AppAuthService extends SafeChangeNotifier {
  AppAuthService._();

  static final AppAuthService instance = AppAuthService._();

  bool _firebaseEnabled = false;
  String? _fallbackSignedInEmail;
  String? _lastAuthErrorMessage;
  StreamSubscription<User?>? _firebaseAuthSubscription;

  bool get isFirebaseEnabled => _firebaseEnabled;
  String? get lastAuthErrorMessage => _lastAuthErrorMessage;

  String _mapFirebaseAuthError(FirebaseAuthException error) {
    switch (error.code) {
      case 'invalid-credential':
      case 'invalid-email':
      case 'wrong-password':
      case 'user-not-found':
        return 'Incorrect email or password.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak. Use at least 6 characters.';
      case 'network-request-failed':
        return 'Network error. Check your connection and try again.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      default:
        return 'Authentication failed. Please try again.';
    }
  }

  bool get isSignedIn {
    if (_firebaseEnabled) {
      return FirebaseAuth.instance.currentUser != null;
    }

    return _fallbackSignedInEmail != null;
  }

  String? get currentUserEmail {
    if (_firebaseEnabled) {
      return FirebaseAuth.instance.currentUser?.email;
    }

    return _fallbackSignedInEmail;
  }

  bool get isAdmin {
    final email = currentUserEmail?.toLowerCase() ?? '';
    // Admin emails - can be extended to use database flags
    const adminEmails = <String>[
      'admin@studybuddy.com',
      'admin@example.com',
      'demo@studybuddy.com',
    ];
    return adminEmails.contains(email);
  }

  Future<void> initialize() async {
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _firebaseEnabled = true;

      await _firebaseAuthSubscription?.cancel();
      _firebaseAuthSubscription = FirebaseAuth.instance
          .authStateChanges()
          .listen((user) async {
            if (user == null) {
              await FileService.instance.clearLoadedFiles();
            } else {
              await FileService.instance.refreshFiles();
            }
            notifyListeners();
          });
    } catch (e) {
      // Fallback keeps the app usable until Firebase config files are added.
      _firebaseEnabled = false;
      if (kDebugMode) {
        print('Firebase initialization failed: $e');
        print('Using FakeAuthService for offline-first mode');
      }
      // Initialize FakeAuthService to load persisted user credentials
      await FakeAuthService.instance.initialize();
      // Restore the previously signed-in user session
      _fallbackSignedInEmail = FakeAuthService.instance.currentSignedInEmail;
    }

    notifyListeners();
  }

  Future<bool> login(String email, String password) async {
    if (!_firebaseEnabled) {
      // Use async method to ensure persistence completes
      final success = await FakeAuthService.instance.loginAsync(
        email,
        password,
      );
      if (success) {
        _fallbackSignedInEmail = email.trim().toLowerCase();
        _lastAuthErrorMessage = null;
        // Log user login activity
        await ActivityLoggerService.instance.logActivity(
          type: ActivityType.userLogin,
          description: 'User logged in',
          metadata: {'email': email.trim().toLowerCase()},
        );
        notifyListeners();
      } else {
        _lastAuthErrorMessage = 'Incorrect email or password.';
      }
      return success;
    }

    try {
      await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );
      _lastAuthErrorMessage = null;

      await FileService.instance.refreshFiles();

      // Verify credentials in Firestore and update last login
      await UserCredentialsService.instance.verifyUserCredentials(
        email.trim(),
        password.trim(),
      );

      // Log user login activity
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.userLogin,
        description: 'User logged in',
        metadata: {'email': email.trim()},
      );
      return true;
    } on FirebaseAuthException catch (error) {
      _lastAuthErrorMessage = _mapFirebaseAuthError(error);
      return false;
    } catch (_) {
      _lastAuthErrorMessage = 'Authentication failed. Please try again.';
      return false;
    }
  }

  Future<bool> register(String email, String password) async {
    if (!_firebaseEnabled) {
      // Use async method to ensure persistence completes
      final success = await FakeAuthService.instance.registerAsync(
        email,
        password,
      );
      if (success) {
        _fallbackSignedInEmail = email.trim().toLowerCase();
        _lastAuthErrorMessage = null;
        // Log user registration activity
        await ActivityLoggerService.instance.logActivity(
          type: ActivityType.userRegistration,
          description: 'New user registered',
          metadata: {'email': email.trim().toLowerCase()},
        );
        notifyListeners();
      } else {
        _lastAuthErrorMessage = 'This email is already registered.';
      }
      return success;
    }

    try {
      await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password.trim(),
      );

      // Store user credentials in Firestore for future logins
      final credentialsStored = await UserCredentialsService.instance
          .registerUser(email.trim(), password.trim());

      if (!credentialsStored) {
        if (kDebugMode) {
          print('Warning: Failed to store user credentials in Firestore');
        }
      }

      _lastAuthErrorMessage = null;
      // Log user registration activity
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.userRegistration,
        description: 'New user registered',
        metadata: {'email': email.trim()},
      );

      await FileService.instance.refreshFiles();

      return true;
    } on FirebaseAuthException catch (error) {
      _lastAuthErrorMessage = _mapFirebaseAuthError(error);
      return false;
    } catch (_) {
      _lastAuthErrorMessage = 'Unable to create account right now.';
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _lastAuthErrorMessage = null;

    if (!_firebaseEnabled) {
      // Google sign-in not supported in offline mode
      _lastAuthErrorMessage =
          'Firebase is not enabled. Please use email/password login.';
      return false;
    }

    try {
      // In a real app, you would use google_sign_in package
      // For now, this is a placeholder that shows the integration point
      _lastAuthErrorMessage =
          'Google sign-in not yet configured. Please use email/password login.';
      return false;

      // Uncomment below when google_sign_in is properly configured:
      /*
      final GoogleSignIn googleSignIn = GoogleSignIn();
      final GoogleSignInAccount? googleUser = await googleSignIn.signIn();
      
      if (googleUser == null) {
        _lastAuthErrorMessage = 'Google sign-in cancelled.';
        return false;
      }

      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      await FirebaseAuth.instance.signInWithCredential(credential);
      
      _lastAuthErrorMessage = null;
      await FileService.instance.refreshFiles();
      
      // Log user login activity
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.userLogin,
        description: 'User logged in via Google',
        metadata: {'email': FirebaseAuth.instance.currentUser?.email},
      );
      
      notifyListeners();
      return true;
      */
    } catch (e) {
      _lastAuthErrorMessage = 'Google sign-in failed: ${e.toString()}';
      return false;
    }
  }

  Future<bool> resetPassword(String email) async {
    _lastAuthErrorMessage = null;

    if (!_firebaseEnabled) {
      _lastAuthErrorMessage =
          'Password reset requires Firebase. Please contact support.';
      debugPrint('❌ Password reset: Firebase not enabled');
      return false;
    }

    try {
      debugPrint('🔄 Attempting to send password reset email to: $email');
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email.trim());

      debugPrint('✅ Password reset email sent successfully to: $email');

      // Log password reset request
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType
            .userLogin, // Using userLogin type, could create new type for password reset
        description: 'Password reset email requested',
        metadata: {'email': email.trim()},
      );

      _lastAuthErrorMessage = null;
      return true;
    } on FirebaseAuthException catch (error) {
      debugPrint('❌ Firebase Exception (${error.code}): ${error.message}');

      switch (error.code) {
        case 'user-not-found':
          // For security, don't reveal if email exists
          debugPrint(
            '⚠️  Email not found in Firebase (security: returning true anyway)',
          );
          _lastAuthErrorMessage = null;
          return true; // Return true to show generic success message
        case 'invalid-email':
          debugPrint('❌ Invalid email format');
          _lastAuthErrorMessage = 'Invalid email address.';
          return false;
        case 'network-request-failed':
          debugPrint('❌ Network error occurred');
          _lastAuthErrorMessage =
              'Network error. Check your connection and try again.';
          return false;
        case 'too-many-requests':
          debugPrint('❌ Too many password reset attempts');
          _lastAuthErrorMessage =
              'Too many reset attempts. Please try again later.';
          return false;
        default:
          debugPrint(
            '❌ Unknown Firebase error: ${error.code} - ${error.message}',
          );
          _lastAuthErrorMessage =
              'Unable to send reset email. Please try again.';
          return false;
      }
    } catch (e, st) {
      debugPrint('❌ Unexpected error in resetPassword: $e\n$st');
      _lastAuthErrorMessage = 'An error occurred. Please try again.';
      return false;
    }
  }

  Future<void> signOut() async {
    if (!_firebaseEnabled) {
      final email = _fallbackSignedInEmail;
      _fallbackSignedInEmail = null;
      _lastAuthErrorMessage = null;
      // Clear the persisted session
      await FakeAuthService.instance.clearCurrentUser();
      // Log user logout activity
      if (email != null) {
        await ActivityLoggerService.instance.logActivity(
          type: ActivityType.userLogout,
          description: 'User logged out',
          metadata: {'email': email},
        );
      }
      notifyListeners();
      return;
    }

    final email = FirebaseAuth.instance.currentUser?.email;
    await FirebaseAuth.instance.signOut();
    _lastAuthErrorMessage = null;

    await FileService.instance.clearLoadedFiles();

    // Log user logout activity
    if (email != null) {
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.userLogout,
        description: 'User logged out',
        metadata: {'email': email},
      );
    }
    notifyListeners();
  }
}
