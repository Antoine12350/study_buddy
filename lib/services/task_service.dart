import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_auth_service.dart';
import 'activity_logger_service.dart';
import 'safe_change_notifier.dart';

class StudyTask {
  const StudyTask({
    required this.id,
    required this.title,
    required this.subject,
    required this.dueAt,
    required this.completed,
  });

  final String id;
  final String title;
  final String subject;
  final DateTime dueAt;
  final bool completed;

  StudyTask copyWith({
    String? id,
    String? title,
    String? subject,
    DateTime? dueAt,
    bool? completed,
  }) {
    return StudyTask(
      id: id ?? this.id,
      title: title ?? this.title,
      subject: subject ?? this.subject,
      dueAt: dueAt ?? this.dueAt,
      completed: completed ?? this.completed,
    );
  }
}

class TaskService extends SafeChangeNotifier {
  TaskService._();

  static final TaskService instance = TaskService._();

  final Map<String, List<StudyTask>> _tasksByEmail = <String, List<StudyTask>>{
    'demo@studybuddy.com': <StudyTask>[
      StudyTask(
        id: 'demo-1',
        title: 'Lab Report Due',
        subject: 'Chemistry',
        dueAt: DateTime(2026, 4, 12),
        completed: true,
      ),
      StudyTask(
        id: 'demo-2',
        title: 'Group Meeting',
        subject: 'Architecture',
        dueAt: DateTime(2026, 4, 13),
        completed: false,
      ),
      StudyTask(
        id: 'demo-3',
        title: 'Review Calculus',
        subject: 'Mathematics',
        dueAt: DateTime(2026, 4, 14),
        completed: false,
      ),
    ],
  };
  final Set<String> _loadingEmails = <String>{};
  int _idCounter = 0;

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  List<StudyTask> getTasks(String email) {
    final normalizedEmail = _normalizeEmail(email);
    final tasks = _tasksByEmail[normalizedEmail] ?? <StudyTask>[];
    final sorted = List<StudyTask>.from(tasks)
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
    return sorted;
  }

  List<StudyTask> getUpcomingTasks(String email, {int limit = 3}) {
    final now = DateTime.now();
    final pending = getTasks(email)
        .where(
          (t) =>
              !t.completed &&
              !t.dueAt.isBefore(DateTime(now.year, now.month, now.day)),
        )
        .toList();
    return pending.take(limit).toList();
  }

  Future<void> ensureTasksLoaded(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (_tasksByEmail.containsKey(normalizedEmail)) {
      return;
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _tasksByEmail[normalizedEmail] = <StudyTask>[];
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
          .collection('tasks')
          .orderBy('dueAt')
          .get();

      final tasks = snapshot.docs.map((doc) {
        final data = doc.data();
        final dueAt = (data['dueAt'] as Timestamp?)?.toDate() ?? DateTime.now();
        return StudyTask(
          id: doc.id,
          title: (data['title'] as String? ?? '').trim(),
          subject: (data['subject'] as String? ?? '').trim(),
          dueAt: dueAt,
          completed: data['completed'] as bool? ?? false,
        );
      }).toList();

      _tasksByEmail[normalizedEmail] = tasks;
      notifyListeners();
    } catch (_) {
      _tasksByEmail[normalizedEmail] =
          _tasksByEmail[normalizedEmail] ?? <StudyTask>[];
      notifyListeners();
    } finally {
      _loadingEmails.remove(normalizedEmail);
    }
  }

  Future<void> addTask({
    required String email,
    required String title,
    required String subject,
    required DateTime dueAt,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final task = StudyTask(
      id: 'local-${_idCounter++}',
      title: title.trim(),
      subject: subject.trim(),
      dueAt: dueAt,
      completed: false,
    );

    final tasks = List<StudyTask>.from(
      _tasksByEmail[normalizedEmail] ?? <StudyTask>[],
    )..add(task);
    _tasksByEmail[normalizedEmail] = tasks;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.taskCreated,
      description: 'Task created: ${task.title}',
      metadata: {'title': task.title, 'subject': task.subject},
    );

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('tasks')
          .add({
            'email': normalizedEmail,
            'title': task.title,
            'subject': task.subject,
            'dueAt': Timestamp.fromDate(dueAt),
            'completed': false,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      final updatedTasks = List<StudyTask>.from(
        _tasksByEmail[normalizedEmail] ?? <StudyTask>[],
      );
      final index = updatedTasks.indexWhere((t) => t.id == task.id);
      if (index >= 0) {
        updatedTasks[index] = updatedTasks[index].copyWith(id: doc.id);
        _tasksByEmail[normalizedEmail] = updatedTasks;
        notifyListeners();
      }
    } catch (_) {
      // Keep local task for offline/fallback behavior.
    }
  }

  Future<void> updateTask({
    required String email,
    required String taskId,
    required String title,
    required String subject,
    required DateTime dueAt,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final tasks = List<StudyTask>.from(
      _tasksByEmail[normalizedEmail] ?? <StudyTask>[],
    );
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index < 0) {
      return;
    }

    final updated = tasks[index].copyWith(
      title: title.trim(),
      subject: subject.trim(),
      dueAt: dueAt,
    );
    tasks[index] = updated;
    _tasksByEmail[normalizedEmail] = tasks;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.taskUpdated,
      description: 'Task updated: ${updated.title}',
      metadata: {'title': updated.title, 'subject': updated.subject},
    );

    if (!AppAuthService.instance.isFirebaseEnabled ||
        taskId.startsWith('local-')) {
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
          .collection('tasks')
          .doc(taskId)
          .set({
            'title': updated.title,
            'subject': updated.subject,
            'dueAt': Timestamp.fromDate(updated.dueAt),
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Keep local state if remote update fails.
    }
  }

  Future<void> deleteTask(String email, String taskId) async {
    final normalizedEmail = _normalizeEmail(email);
    final tasks = List<StudyTask>.from(
      _tasksByEmail[normalizedEmail] ?? <StudyTask>[],
    );
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index < 0) {
      return;
    }

    final deletedTitle = tasks[index].title;
    tasks.removeAt(index);
    _tasksByEmail[normalizedEmail] = tasks;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.taskDeleted,
      description: 'Task deleted: $deletedTitle',
      metadata: {'taskId': taskId, 'title': deletedTitle},
    );

    if (!AppAuthService.instance.isFirebaseEnabled ||
        taskId.startsWith('local-')) {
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
          .collection('tasks')
          .doc(taskId)
          .delete();
    } catch (_) {
      // Keep local state if remote delete fails.
    }
  }

  Future<void> toggleTask(String email, String taskId) async {
    final normalizedEmail = _normalizeEmail(email);
    final tasks = List<StudyTask>.from(
      _tasksByEmail[normalizedEmail] ?? <StudyTask>[],
    );
    final index = tasks.indexWhere((t) => t.id == taskId);
    if (index < 0) {
      return;
    }

    final updated = tasks[index].copyWith(completed: !tasks[index].completed);
    tasks[index] = updated;
    _tasksByEmail[normalizedEmail] = tasks;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: updated.completed
          ? ActivityType.taskCompleted
          : ActivityType.taskUpdated,
      description: updated.completed
          ? 'Task completed: ${updated.title}'
          : 'Task marked incomplete: ${updated.title}',
      metadata: {
        'taskId': taskId,
        'title': updated.title,
        'completed': updated.completed,
      },
    );

    if (!AppAuthService.instance.isFirebaseEnabled ||
        taskId.startsWith('local-')) {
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
          .collection('tasks')
          .doc(taskId)
          .set({
            'completed': updated.completed,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Keep local state if remote update fails.
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _tasksByEmail
      ..clear()
      ..addAll({
        'demo@studybuddy.com': <StudyTask>[
          StudyTask(
            id: 'demo-1',
            title: 'Lab Report Due',
            subject: 'Chemistry',
            dueAt: DateTime(2026, 4, 12),
            completed: true,
          ),
          StudyTask(
            id: 'demo-2',
            title: 'Group Meeting',
            subject: 'Architecture',
            dueAt: DateTime(2026, 4, 13),
            completed: false,
          ),
          StudyTask(
            id: 'demo-3',
            title: 'Review Calculus',
            subject: 'Mathematics',
            dueAt: DateTime(2026, 4, 14),
            completed: false,
          ),
        ],
      });
    _loadingEmails.clear();
    _idCounter = 0;
    notifyListeners();
  }
}
