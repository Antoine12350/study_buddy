import 'package:shared_preferences/shared_preferences.dart';

class FakeAuthService {
  FakeAuthService._();

  static final FakeAuthService instance = FakeAuthService._();

  final Map<String, String> _users = {
    'demo@studybuddy.com': '12345678',
    'admin@studybuddy.com': 'admin123',
  };
  SharedPreferences? _prefs;
  String? _currentSignedInEmail;
  static const String _storageKey = 'studybuddy_users';
  static const String _currentUserKey = 'studybuddy_current_user';

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _normalizePassword(String password) => password.trim();

  /// Initialize FakeAuthService and load persisted user credentials
  Future<void> initialize() async {
    try {
      _prefs = await SharedPreferences.getInstance();
      await _loadPersistedUsers();
      await _loadCurrentUser();
    } catch (_) {
      // If SharedPreferences fails, continue with in-memory storage
    }
  }

  /// Load the previously signed-in user
  Future<void> _loadCurrentUser() async {
    if (_prefs == null) return;

    try {
      final email = _prefs!.getString(_currentUserKey);
      if (email != null && email.isNotEmpty) {
        _currentSignedInEmail = email;
      }
    } catch (_) {
      // If loading fails, no user is automatically logged in
    }
  }

  /// Get the current signed-in user email (for session restoration)
  String? get currentSignedInEmail => _currentSignedInEmail;

  /// Load previously registered users from persistent storage
  Future<void> _loadPersistedUsers() async {
    if (_prefs == null) return;

    try {
      final String? usersJson = _prefs!.getString(_storageKey);
      if (usersJson != null && usersJson.isNotEmpty) {
        // Parse the JSON string back to a map
        // Format: "email1:password1,email2:password2,..."
        final parts = usersJson.split(',');
        for (final part in parts) {
          if (part.contains(':')) {
            final components = part.split(':');
            if (components.length == 2) {
              final email = components[0];
              final password = components[1];
              if (email.isNotEmpty && password.isNotEmpty) {
                _users[email] = password;
              }
            }
          }
        }
      }
    } catch (_) {
      // If loading fails, continue with current users
    }
  }

  /// Save all registered users to persistent storage
  Future<void> _persistUsers() async {
    if (_prefs == null) return;

    try {
      // Format: "email1:password1,email2:password2,..."
      final usersList = _users.entries
          .map((entry) => '${entry.key}:${entry.value}')
          .join(',');
      await _prefs!.setString(_storageKey, usersList);
    } catch (_) {
      // If persistence fails, users are still stored in memory
    }
  }

  bool register(String email, String password) {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPassword = _normalizePassword(password);

    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      return false;
    }

    if (_users.containsKey(normalizedEmail)) {
      return false;
    }

    _users[normalizedEmail] = normalizedPassword;
    // Set as current signed-in user
    _currentSignedInEmail = normalizedEmail;
    // Persist both the new user and current session
    _persistUsers();
    _persistCurrentUser();
    return true;
  }

  Future<bool> loginAsync(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPassword = _normalizePassword(password);

    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      return false;
    }

    if (_users[normalizedEmail] == normalizedPassword) {
      _currentSignedInEmail = normalizedEmail;
      // Persist the current user - AWAIT THIS
      await _persistCurrentUser();
      return true;
    }
    return false;
  }

  Future<bool> registerAsync(String email, String password) async {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPassword = _normalizePassword(password);

    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      return false;
    }

    if (_users.containsKey(normalizedEmail)) {
      return false;
    }

    _users[normalizedEmail] = normalizedPassword;
    // Set as current signed-in user
    _currentSignedInEmail = normalizedEmail;
    // Persist both the new user and current session - AWAIT THESE
    await _persistUsers();
    await _persistCurrentUser();
    return true;
  }

  bool login(String email, String password) {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedPassword = _normalizePassword(password);

    if (normalizedEmail.isEmpty || normalizedPassword.isEmpty) {
      return false;
    }

    if (_users[normalizedEmail] == normalizedPassword) {
      _currentSignedInEmail = normalizedEmail;
      // Persist the current user immediately
      _persistCurrentUser();
      return true;
    }
    return false;
  }

  /// Save the currently signed-in user to persistent storage
  Future<void> _persistCurrentUser() async {
    if (_prefs == null || _currentSignedInEmail == null) return;

    try {
      await _prefs!.setString(_currentUserKey, _currentSignedInEmail!);
    } catch (_) {
      // If persistence fails, user is still logged in during this session
    }
  }

  /// Clear the current signed-in user (sign out)
  Future<void> clearCurrentUser() async {
    _currentSignedInEmail = null;
    if (_prefs != null) {
      try {
        await _prefs!.remove(_currentUserKey);
      } catch (_) {
        // Ignore errors
      }
    }
  }

  /// Clear all persisted data (for testing or sign out all)
  Future<void> clearPersistedData() async {
    _currentSignedInEmail = null;
    if (_prefs != null) {
      try {
        await _prefs!.remove(_storageKey);
        await _prefs!.remove(_currentUserKey);
      } catch (_) {
        // Ignore errors
      }
    }
  }
}
