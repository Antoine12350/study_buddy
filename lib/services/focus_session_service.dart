import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:audioplayers/audioplayers.dart';

import 'app_auth_service.dart';
import 'activity_logger_service.dart';
import 'safe_change_notifier.dart';

class FocusSession {
  const FocusSession({
    required this.id,
    required this.subject,
    required this.durationMinutes,
    required this.startedAt,
    required this.completedAt,
  });

  final String id;
  final String subject;
  final int durationMinutes;
  final DateTime startedAt;
  final DateTime completedAt;

  int get durationSeconds => durationMinutes * 60;
}

class FocusSessionService extends SafeChangeNotifier {
  FocusSessionService._();

  static final FocusSessionService instance = FocusSessionService._();

  final Map<String, List<FocusSession>> _sessionsByEmail =
      <String, List<FocusSession>>{
        'demo@studybuddy.com': <FocusSession>[
          FocusSession(
            id: 'demo-session-1',
            subject: 'Chemistry',
            durationMinutes: 25,
            startedAt: DateTime(2026, 4, 10, 9),
            completedAt: DateTime(2026, 4, 10, 9, 25),
          ),
          FocusSession(
            id: 'demo-session-2',
            subject: 'Mathematics',
            durationMinutes: 30,
            startedAt: DateTime(2026, 4, 11, 11),
            completedAt: DateTime(2026, 4, 11, 11, 30),
          ),
        ],
      };
  final Set<String> _loadingEmails = <String>{};
  Timer? _ticker;
  final AudioPlayer _audioPlayer = AudioPlayer();
  String? _activeEmail;
  String? _activeSubject;
  String? _activeSessionId;
  int _activeDurationMinutes = 25;
  DateTime? _activeStartedAt;
  DateTime? _activeEndsAt;
  bool _isRunning = false;
  int _idCounter = 0;

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  List<FocusSession> getSessions(String email) {
    final normalizedEmail = _normalizeEmail(email);
    final sessions = _sessionsByEmail[normalizedEmail] ?? <FocusSession>[];
    final sorted = List<FocusSession>.from(sessions)
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    return sorted;
  }

  int getWeeklyStudyMinutes(String email) {
    final now = DateTime.now();
    final weekStart = DateTime(
      now.year,
      now.month,
      now.day,
    ).subtract(Duration(days: now.weekday - 1));
    return getSessions(email)
        .where((session) => !session.completedAt.isBefore(weekStart))
        .fold<int>(0, (total, session) => total + session.durationMinutes);
  }

  bool get isRunning => _isRunning;

  String? get activeSubject => _activeSubject;

  int get activeDurationMinutes => _activeDurationMinutes;

  int get remainingSeconds {
    final endsAt = _activeEndsAt;
    if (!_isRunning || endsAt == null) {
      return _activeDurationMinutes * 60;
    }

    final remaining = endsAt.difference(DateTime.now()).inSeconds;
    return remaining > 0 ? remaining : 0;
  }

  int get elapsedSeconds {
    return _activeDurationMinutes * 60 - remainingSeconds;
  }

  /// Play alarm sound when session ends
  Future<void> _playAlarmSound() async {
    try {
      // Play a system notification sound
      await _audioPlayer.play(AssetSource('sounds/alarm.wav'));
    } catch (_) {
      // If alarm file not found, try playing system beep
      try {
        // Alternative: simple beep tone
        await _audioPlayer.play(AssetSource('sounds/beep.wav'));
      } catch (_) {
        // If custom sounds not available, silently continue
        // The session still completes successfully
      }
    }
  }

  Future<void> ensureSessionsLoaded(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (_sessionsByEmail.containsKey(normalizedEmail)) {
      return;
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _sessionsByEmail[normalizedEmail] = <FocusSession>[];
      notifyListeners();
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
      final snapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('focus_sessions')
          .orderBy('completedAt', descending: true)
          .get();

      final sessions = snapshot.docs.map((doc) {
        final data = doc.data();
        final startedAt =
            (data['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        final completedAt =
            (data['completedAt'] as Timestamp?)?.toDate() ?? startedAt;
        return FocusSession(
          id: doc.id,
          subject: (data['subject'] as String? ?? 'Study').trim(),
          durationMinutes: (data['durationMinutes'] as int?) ?? 25,
          startedAt: startedAt,
          completedAt: completedAt,
        );
      }).toList();

      _sessionsByEmail[normalizedEmail] = sessions;
      notifyListeners();
    } catch (_) {
      _sessionsByEmail[normalizedEmail] =
          _sessionsByEmail[normalizedEmail] ?? <FocusSession>[];
      notifyListeners();
    } finally {
      _loadingEmails.remove(normalizedEmail);
    }
  }

  void startSession({
    required String email,
    required String subject,
    required int durationMinutes,
  }) {
    final normalizedEmail = _normalizeEmail(email);
    _activeEmail = normalizedEmail;
    _activeSubject = subject.trim().isEmpty ? 'Study' : subject.trim();
    _activeDurationMinutes = durationMinutes;
    _activeStartedAt = DateTime.now();
    _activeEndsAt = _activeStartedAt!.add(Duration(minutes: durationMinutes));
    _activeSessionId = 'local-session-${_idCounter++}';
    _isRunning = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isRunning) {
        if (remainingSeconds <= 0) {
          completeSession();
        } else {
          notifyListeners();
        }
      }
    });
    notifyListeners();
  }

  void pauseSession() {
    if (!_isRunning || _activeStartedAt == null || _activeEndsAt == null) {
      return;
    }

    final remaining = remainingSeconds;
    _activeDurationMinutes = (remaining / 60).ceil().clamp(1, 999);
    _activeEndsAt = null;
    _isRunning = false;
    _ticker?.cancel();
    _ticker = null;
    notifyListeners();
  }

  void resumeSession() {
    if (_isRunning || _activeEmail == null || _activeSubject == null) {
      return;
    }

    _activeStartedAt ??= DateTime.now();
    _activeEndsAt = DateTime.now().add(
      Duration(minutes: _activeDurationMinutes),
    );
    _isRunning = true;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_isRunning) {
        if (remainingSeconds <= 0) {
          completeSession();
        } else {
          notifyListeners();
        }
      }
    });
    notifyListeners();
  }

  Future<void> completeSession() async {
    final email = _activeEmail;
    final subject = _activeSubject;
    final startedAt = _activeStartedAt;
    if (email == null || subject == null || startedAt == null) {
      return;
    }

    // Play alarm sound to notify user
    await _playAlarmSound();

    final completedAt = DateTime.now();
    final session = FocusSession(
      id: _activeSessionId ?? 'local-session-${_idCounter++}',
      subject: subject,
      durationMinutes: _activeDurationMinutes,
      startedAt: startedAt,
      completedAt: completedAt,
    );

    final sessions = List<FocusSession>.from(
      _sessionsByEmail[email] ?? <FocusSession>[],
    )..insert(0, session);
    _sessionsByEmail[email] = sessions;

    _ticker?.cancel();
    _ticker = null;
    _activeSubject = null;
    _activeStartedAt = null;
    _activeEndsAt = null;
    _activeSessionId = null;
    _isRunning = false;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.focusSessionEnded,
      description:
          'Focus session completed: $subject ($_activeDurationMinutes min)',
      metadata: {'subject': subject, 'duration': _activeDurationMinutes},
    );

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('focus_sessions')
          .add({
            'email': email,
            'subject': session.subject,
            'durationMinutes': session.durationMinutes,
            'startedAt': Timestamp.fromDate(session.startedAt),
            'completedAt': Timestamp.fromDate(session.completedAt),
            'createdAt': FieldValue.serverTimestamp(),
          });
    } catch (_) {
      // Keep local session history if remote save fails.
    }
  }

  void resetCurrentSession() {
    _ticker?.cancel();
    _ticker = null;
    _activeEmail = null;
    _activeSubject = null;
    _activeSessionId = null;
    _activeStartedAt = null;
    _activeEndsAt = null;
    _activeDurationMinutes = 25;
    _isRunning = false;
    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting() {
    _sessionsByEmail
      ..clear()
      ..addAll({
        'demo@studybuddy.com': <FocusSession>[
          FocusSession(
            id: 'demo-session-1',
            subject: 'Chemistry',
            durationMinutes: 25,
            startedAt: DateTime(2026, 4, 10, 9),
            completedAt: DateTime(2026, 4, 10, 9, 25),
          ),
          FocusSession(
            id: 'demo-session-2',
            subject: 'Mathematics',
            durationMinutes: 30,
            startedAt: DateTime(2026, 4, 11, 11),
            completedAt: DateTime(2026, 4, 11, 11, 30),
          ),
        ],
      });
    _loadingEmails.clear();
    resetCurrentSession();
    _idCounter = 0;
  }
}
