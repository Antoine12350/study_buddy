import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'app_auth_service.dart';
import 'activity_logger_service.dart';
import 'safe_change_notifier.dart';

class NoteFolder {
  const NoteFolder({
    required this.id,
    required this.name,
    required this.colorValue,
  });

  final String id;
  final String name;
  final int colorValue;

  Color get color => Color(colorValue);

  NoteFolder copyWith({String? id, String? name, int? colorValue}) {
    return NoteFolder(
      id: id ?? this.id,
      name: name ?? this.name,
      colorValue: colorValue ?? this.colorValue,
    );
  }
}

class StudyNote {
  const StudyNote({
    required this.id,
    required this.folderId,
    required this.title,
    required this.body,
    required this.tags,
    required this.updatedAt,
  });

  final String id;
  final String folderId;
  final String title;
  final String body;
  final List<String> tags;
  final DateTime updatedAt;

  StudyNote copyWith({
    String? id,
    String? folderId,
    String? title,
    String? body,
    List<String>? tags,
    DateTime? updatedAt,
  }) {
    return StudyNote(
      id: id ?? this.id,
      folderId: folderId ?? this.folderId,
      title: title ?? this.title,
      body: body ?? this.body,
      tags: tags ?? this.tags,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class NotesService extends SafeChangeNotifier {
  NotesService._();

  static final NotesService instance = NotesService._();

  final Map<String, List<NoteFolder>> _foldersByEmail =
      <String, List<NoteFolder>>{};
  final Map<String, List<StudyNote>> _notesByEmail =
      <String, List<StudyNote>>{};
  final Set<String> _loadingEmails = <String>{};
  int _idCounter = 0;

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  NoteFolder _folderFromData(String id, Map<String, dynamic> data) {
    return NoteFolder(
      id: id,
      name: (data['name'] as String? ?? '').trim(),
      colorValue: (data['colorValue'] as int?) ?? 0xFF0A9D46,
    );
  }

  StudyNote _noteFromData(String id, Map<String, dynamic> data) {
    final rawTags = data['tags'];
    final tags = rawTags is List
        ? rawTags
              .whereType<String>()
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty)
              .toList()
        : <String>[];

    return StudyNote(
      id: id,
      folderId: (data['folderId'] as String? ?? '').trim(),
      title: (data['title'] as String? ?? '').trim(),
      body: (data['body'] as String? ?? '').trim(),
      tags: tags,
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Future<void> ensureLibraryLoaded(String email) async {
    final normalizedEmail = _normalizeEmail(email);
    if (_foldersByEmail.containsKey(normalizedEmail) ||
        _notesByEmail.containsKey(normalizedEmail)) {
      return;
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _foldersByEmail[normalizedEmail] = <NoteFolder>[];
      _notesByEmail[normalizedEmail] = <StudyNote>[];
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
      final folderSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('note_folders')
          .orderBy('name')
          .get();
      final noteSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('notes')
          .orderBy('updatedAt', descending: true)
          .get();

      final folders = folderSnapshot.docs
          .map((doc) {
            return _folderFromData(doc.id, doc.data());
          })
          .where((folder) => folder.name.isNotEmpty)
          .toList();

      final notes = noteSnapshot.docs
          .map((doc) {
            return _noteFromData(doc.id, doc.data());
          })
          .where((note) => note.title.isNotEmpty)
          .toList();

      _foldersByEmail[normalizedEmail] = folders;
      _notesByEmail[normalizedEmail] = notes;
      notifyListeners();
    } catch (_) {
      _foldersByEmail[normalizedEmail] =
          _foldersByEmail[normalizedEmail] ?? <NoteFolder>[];
      _notesByEmail[normalizedEmail] =
          _notesByEmail[normalizedEmail] ?? <StudyNote>[];
      notifyListeners();
    } finally {
      _loadingEmails.remove(normalizedEmail);
    }
  }

  List<NoteFolder> getFolders(String email) {
    final normalizedEmail = _normalizeEmail(email);
    final folders = _foldersByEmail[normalizedEmail] ?? <NoteFolder>[];
    final sorted = List<NoteFolder>.from(folders)
      ..sort((a, b) => a.name.compareTo(b.name));
    return sorted;
  }

  NoteFolder? getFolder(String email, String folderId) {
    final normalizedEmail = _normalizeEmail(email);
    final folders = _foldersByEmail[normalizedEmail] ?? <NoteFolder>[];
    for (final folder in folders) {
      if (folder.id == folderId) {
        return folder;
      }
    }
    return null;
  }

  List<StudyNote> getNotes(String email, String folderId) {
    final normalizedEmail = _normalizeEmail(email);
    final notes = _notesByEmail[normalizedEmail] ?? <StudyNote>[];
    final filtered = notes.where((note) => note.folderId == folderId).toList();
    filtered.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return filtered;
  }

  List<StudyNote> searchNotes(String email, String query) {
    final normalizedEmail = _normalizeEmail(email);
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return <StudyNote>[];
    }

    final folders = getFolders(normalizedEmail);
    final folderNamesById = <String, String>{
      for (final folder in folders) folder.id: folder.name,
    };

    final notes = _notesByEmail[normalizedEmail] ?? <StudyNote>[];
    final matches = notes.where((note) {
      final folderName = folderNamesById[note.folderId] ?? '';
      final haystack = <String>[
        note.title,
        note.body,
        folderName,
        ...note.tags,
      ].join(' ').toLowerCase();
      return haystack.contains(normalizedQuery);
    }).toList();

    matches.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    return matches;
  }

  Future<void> addNote({
    required String email,
    required String folderId,
    required String title,
    required String body,
    required List<String> tags,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final note = StudyNote(
      id: 'local-note-${_idCounter++}',
      folderId: folderId,
      title: title.trim(),
      body: body.trim(),
      tags: tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      updatedAt: DateTime.now(),
    );

    final notes = List<StudyNote>.from(
      _notesByEmail[normalizedEmail] ?? <StudyNote>[],
    )..add(note);
    _notesByEmail[normalizedEmail] = notes;
    Future.microtask(() => notifyListeners());

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.noteCreated,
      description: 'Note created: ${note.title}',
      metadata: {'folderId': folderId, 'title': note.title},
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
          .collection('notes')
          .add({
            'folderId': folderId,
            'title': note.title,
            'body': note.body,
            'tags': note.tags,
            'updatedAt': FieldValue.serverTimestamp(),
          });

      final updatedNotes = List<StudyNote>.from(
        _notesByEmail[normalizedEmail] ?? <StudyNote>[],
      );
      final index = updatedNotes.indexWhere(
        (existing) => existing.id == note.id,
      );
      if (index >= 0) {
        updatedNotes[index] = updatedNotes[index].copyWith(id: doc.id);
        _notesByEmail[normalizedEmail] = updatedNotes;
        Future.microtask(() => notifyListeners());
      }
    } catch (_) {
      // Keep local note if remote write fails.
    }
  }

  Future<void> updateNote({
    required String email,
    required String noteId,
    required String folderId,
    required String title,
    required String body,
    required List<String> tags,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final notes = List<StudyNote>.from(
      _notesByEmail[normalizedEmail] ?? <StudyNote>[],
    );
    final index = notes.indexWhere((note) => note.id == noteId);
    if (index < 0) {
      return;
    }

    final updated = notes[index].copyWith(
      folderId: folderId,
      title: title.trim(),
      body: body.trim(),
      tags: tags.map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      updatedAt: DateTime.now(),
    );
    notes[index] = updated;
    _notesByEmail[normalizedEmail] = notes;
    Future.microtask(() => notifyListeners());

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.noteUpdated,
      description: 'Note updated: ${updated.title}',
      metadata: {'noteId': noteId, 'title': updated.title},
    );

    if (!AppAuthService.instance.isFirebaseEnabled ||
        noteId.startsWith('local-note-')) {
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
          .collection('notes')
          .doc(noteId)
          .set({
            'folderId': updated.folderId,
            'title': updated.title,
            'body': updated.body,
            'tags': updated.tags,
            'updatedAt': FieldValue.serverTimestamp(),
          }, SetOptions(merge: true));
    } catch (_) {
      // Keep local note if remote update fails.
    }
  }

  Future<void> deleteNote(String email, String noteId) async {
    final normalizedEmail = _normalizeEmail(email);
    final notes = List<StudyNote>.from(
      _notesByEmail[normalizedEmail] ?? <StudyNote>[],
    );
    final index = notes.indexWhere((note) => note.id == noteId);
    if (index < 0) {
      return;
    }

    final deletedTitle = notes[index].title;
    notes.removeAt(index);
    _notesByEmail[normalizedEmail] = notes;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.noteDeleted,
      description: 'Note deleted: $deletedTitle',
      metadata: {'noteId': noteId, 'title': deletedTitle},
    );

    if (!AppAuthService.instance.isFirebaseEnabled ||
        noteId.startsWith('local-note-')) {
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
          .collection('notes')
          .doc(noteId)
          .delete();
    } catch (_) {
      // Keep local note state if remote delete fails.
    }
  }

  Future<void> addFolder({
    required String email,
    required String name,
    required int colorValue,
  }) async {
    final normalizedEmail = _normalizeEmail(email);
    final folder = NoteFolder(
      id: 'local-folder-${_idCounter++}',
      name: name.trim(),
      colorValue: colorValue,
    );

    final folders = List<NoteFolder>.from(
      _foldersByEmail[normalizedEmail] ?? <NoteFolder>[],
    )..add(folder);
    _foldersByEmail[normalizedEmail] = folders;
    notifyListeners();

    // Log activity
    await ActivityLoggerService.instance.logActivity(
      type: ActivityType.folderCreated,
      description: 'Folder created: ${folder.name}',
      metadata: {'folderId': folder.id, 'name': folder.name},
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
          .collection('note_folders')
          .add({'name': folder.name, 'colorValue': folder.colorValue});

      final updatedFolders = List<NoteFolder>.from(
        _foldersByEmail[normalizedEmail] ?? <NoteFolder>[],
      );
      final index = updatedFolders.indexWhere(
        (existing) => existing.id == folder.id,
      );
      if (index >= 0) {
        updatedFolders[index] = updatedFolders[index].copyWith(
          id: doc.id,
        ); // Note: NoteFolder needs copyWith
        _foldersByEmail[normalizedEmail] = updatedFolders;
        notifyListeners();
      }
    } catch (_) {
      // Keep local folder if remote write fails.
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _foldersByEmail.clear();
    _notesByEmail.clear();
    _loadingEmails.clear();
    _idCounter = 0;
    notifyListeners();
  }
}
