import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_auth_service.dart';
import 'safe_change_notifier.dart';

enum ActivityType {
  userLogin,
  userLogout,
  userRegistration,
  profileUpdate,
  folderCreated,
  noteCreated,
  noteUpdated,
  noteDeleted,
  taskCreated,
  taskUpdated,
  taskDeleted,
  taskCompleted,
  fileUploaded,
  fileDeleted,
  fileDownloaded,
  fileOpened,
  roomCreated,
  roomJoined,
  videoCallStarted,
  messagePosted,
  focusSessionStarted,
  focusSessionEnded,
}

class ActivityLog {
  const ActivityLog({
    required this.id,
    required this.userId,
    required this.userEmail,
    required this.activityType,
    required this.description,
    required this.timestamp,
    this.metadata,
  });

  final String id;
  final String userId;
  final String userEmail;
  final ActivityType activityType;
  final String description;
  final DateTime timestamp;
  final Map<String, dynamic>? metadata;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'userEmail': userEmail,
      'activityType': activityType.toString(),
      'description': description,
      'timestamp': Timestamp.fromDate(timestamp),
      'metadata': metadata ?? {},
    };
  }

  factory ActivityLog.fromJson(String id, Map<String, dynamic> json) {
    return ActivityLog(
      id: id,
      userId: json['userId'] as String? ?? '',
      userEmail: json['userEmail'] as String? ?? '',
      activityType: _parseActivityType(json['activityType'] as String? ?? ''),
      description: json['description'] as String? ?? '',
      timestamp: (json['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      metadata: json['metadata'] as Map<String, dynamic>?,
    );
  }

  static ActivityType _parseActivityType(String value) {
    for (final type in ActivityType.values) {
      if (type.toString() == value) {
        return type;
      }
    }
    return ActivityType.userLogin;
  }
}

class ActivityLoggerService extends SafeChangeNotifier {
  ActivityLoggerService._();

  static final ActivityLoggerService instance = ActivityLoggerService._();

  final List<ActivityLog> _localLogs = <ActivityLog>[];
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _activityListener;

  List<ActivityLog> get allLogs =>
      List<ActivityLog>.from(_localLogs)
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));

  List<ActivityLog> getLogsByUser(String email) {
    final normalized = email.trim().toLowerCase();
    final filtered = _localLogs
        .where((log) => log.userEmail == normalized)
        .toList();
    filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return filtered;
  }

  List<ActivityLog> getLogsByType(ActivityType type) {
    final filtered = _localLogs
        .where((log) => log.activityType == type)
        .toList();
    filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return filtered;
  }

  List<ActivityLog> getLogsInDateRange(DateTime startDate, DateTime endDate) {
    final filtered = _localLogs.where((log) {
      return log.timestamp.isAfter(startDate) &&
          log.timestamp.isBefore(endDate);
    }).toList();
    filtered.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return filtered;
  }

  // Initialize activity logger and load persisted logs from Firebase
  Future<void> initialize() async {
    try {
      if (!AppAuthService.instance.isFirebaseEnabled) {
        if (kDebugMode) {
          print('Firebase not enabled, skipping activity log loading');
        }
        return;
      }

      await loadActivityLogs();
      // Start real-time listener for future activities
      startListeningToActivityUpdates();
    } catch (e) {
      if (kDebugMode) {
        print('Error initializing activity logger: $e');
      }
      // Continue without activity logs - app should still work
    }
  }

  Future<void> logActivity({
    required ActivityType type,
    required String description,
    Map<String, dynamic>? metadata,
  }) async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    try {
      final userId = FirebaseAuth.instance.currentUser?.uid ?? 'unknown';
      final logId = AppAuthService.instance.isFirebaseEnabled
          ? FirebaseFirestore.instance.collection('activity_logs').doc().id
          : 'activity-${DateTime.now().microsecondsSinceEpoch}';

      final log = ActivityLog(
        id: logId,
        userId: userId,
        userEmail: email,
        activityType: type,
        description: description,
        timestamp: DateTime.now(),
        metadata: metadata,
      );

      // Add to local logs
      _localLogs.add(log);
      notifyListeners();

      // Always try to persist to Firebase (not dependent on isFirebaseEnabled)
      try {
        await FirebaseFirestore.instance
            .collection('activity_logs')
            .doc(log.id)
            .set(log.toJson());
      } catch (e) {
        // Keep local log if remote write fails - this is ok
      }
    } catch (e) {
      // Just keep local log
    }
  }

  Future<void> loadActivityLogs() async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('activity_logs')
          .orderBy('timestamp', descending: true)
          .limit(500)
          .get();

      final logs = snapshot.docs.map((doc) {
        return ActivityLog.fromJson(doc.id, doc.data());
      }).toList();

      _localLogs.clear();
      _localLogs.addAll(logs);
      notifyListeners();
    } catch (e) {
      // Silently handle permission errors - activity logs are optional
      // App continues normally without them
    }
  }

  Future<void> clearLogs() async {
    _localLogs.clear();
    notifyListeners();

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('activity_logs')
          .get();
      for (final doc in snapshot.docs) {
        await doc.reference.delete();
      }
    } catch (_) {
      // Ignore errors
    }
  }

  void startListeningToActivityUpdates() {
    // Cancel existing listener if any
    _activityListener?.cancel();

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    try {
      _activityListener = FirebaseFirestore.instance
          .collection('activity_logs')
          .orderBy('timestamp', descending: true)
          .limit(500)
          .snapshots()
          .listen(
            (snapshot) {
              try {
                final logs = snapshot.docs.map((doc) {
                  return ActivityLog.fromJson(doc.id, doc.data());
                }).toList();

                _localLogs.clear();
                _localLogs.addAll(logs);
                notifyListeners();
              } catch (e) {
                if (kDebugMode) {
                  debugPrint('Error parsing activity logs: $e');
                }
              }
            },
            onError: (e) {
              if (kDebugMode && !e.toString().contains('permission-denied')) {
                debugPrint('Activity stream listener error: $e');
              }
              // Permission errors are expected if user doesn't have read access
              // Continue with local logs - this is fine
            },
            cancelOnError: false, // Keep listening even on permission errors
          );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('Note: Could not set up activity log listener: $e');
      }
    }
  }

  @override
  void dispose() {
    _activityListener?.cancel();
    super.dispose();
  }
}
