import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'app_auth_service.dart';
import 'safe_change_notifier.dart';

class RoomMember {
  const RoomMember({
    required this.email,
    required this.name,
    required this.online,
  });

  final String email;
  final String name;
  final bool online;
}

class RoomMessage {
  const RoomMessage({
    required this.id,
    required this.roomId,
    required this.senderEmail,
    required this.senderName,
    required this.text,
    required this.createdAt,
    required this.isCurrentUser,
    this.imageBase64,
    this.fileBase64,
    this.fileName,
  });

  final String id;
  final String roomId;
  final String senderEmail;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final bool isCurrentUser;
  final String? imageBase64; // Base64 encoded image data
  final String? fileBase64; // Base64 encoded file data
  final String? fileName; // Original file name
}

class RoomService extends SafeChangeNotifier {
  RoomService._();

  static final RoomService instance = RoomService._();

  final Map<String, List<RoomMember>> _membersByRoomId =
      <String, List<RoomMember>>{};
  final Map<String, String> _roomTitlesById = <String, String>{};
  final Map<String, String> _roomCreatorsById = <String, String>{};
  final Map<String, bool> _callActiveByRoomId = <String, bool>{};
  final Map<String, List<RoomMessage>> _messagesByRoomId =
      <String, List<RoomMessage>>{};
  final Set<String> _loadingRoomIds = <String>{};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _messageSubscriptions =
      <String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>{};
  final Set<String> _loadingMessageRooms = <String>{};
  bool _hasLoadedAllRooms = false;
  int _messageIdCounter = 0;

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String roomIdFromTitle(String title) {
    return title
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-|-$'), '');
  }

  List<RoomMember> getMembers(String roomId) {
    final members = _membersByRoomId[roomId] ?? <RoomMember>[];
    final sorted = List<RoomMember>.from(members)
      ..sort((a, b) => a.name.compareTo(b.name));
    return sorted;
  }

  Map<String, List<RoomMember>> get rooms =>
      Map<String, List<RoomMember>>.from(_membersByRoomId);

  String? getRoomTitle(String roomId) => _roomTitlesById[roomId];

  String? getRoomCreatorEmail(String roomId) => _roomCreatorsById[roomId];

  bool isRoomCreator(String roomId, String email) {
    return _roomCreatorsById[roomId] == _normalizeEmail(email);
  }

  bool isCallActive(String roomId) => _callActiveByRoomId[roomId] ?? false;

  Map<String, String> getRoomTitles() =>
      Map<String, String>.from(_roomTitlesById);

  void _applyRoomMetadata(String roomId, Map<String, dynamic> data) {
    final title = data['title'] as String?;
    final creatorEmail = (data['creatorEmail'] as String? ?? '')
        .trim()
        .toLowerCase();
    final callActive = data['callActive'] as bool? ?? false;

    if (title != null) {
      _roomTitlesById[roomId] = title;
    }
    if (creatorEmail.isNotEmpty) {
      _roomCreatorsById[roomId] = creatorEmail;
    }
    _callActiveByRoomId[roomId] = callActive;
  }

  // Admin-level methods to get comprehensive data
  Future<List<Map<String, dynamic>>> getAllRoomsWithStats() async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return [];
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .get();

      final rooms = <Map<String, dynamic>>[];
      for (final doc in snapshot.docs) {
        final roomId = doc.id;
        final data = doc.data();
        final title = data['title'] as String? ?? roomId;

        _applyRoomMetadata(roomId, data);

        // Get member count
        final membersSnapshot = await FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomId)
            .collection('members')
            .get();

        // Get message count
        final messagesSnapshot = await FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomId)
            .collection('messages')
            .get();

        rooms.add({
          'roomId': roomId,
          'title': title,
          'creatorEmail': data['creatorEmail'] as String? ?? 'Unknown',
          'creatorName': data['creatorName'] as String? ?? 'Unknown',
          'memberCount': membersSnapshot.size,
          'messageCount': messagesSnapshot.size,
          'createdAt':
              (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
          'updatedAt':
              (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        });
      }

      return rooms;
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching all rooms: $e');
      }
      return [];
    }
  }

  Future<List<Map<String, dynamic>>> getAllRoomMembers() async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return [];
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collectionGroup('members')
          .get();

      final members = <String, Map<String, dynamic>>{};
      for (final doc in snapshot.docs) {
        final data = doc.data();
        final email = (data['email'] as String? ?? '').trim().toLowerCase();

        if (email.isNotEmpty) {
          if (!members.containsKey(email)) {
            members[email] = {
              'email': email,
              'name': (data['name'] as String? ?? 'Student').trim(),
              'rooms': <String>[],
              'lastActiveAt': data['lastActiveAt'] as Timestamp?,
            };
          }

          final roomId = doc.reference.parent.parent?.id;
          if (roomId != null &&
              !((members[email]?['rooms'] as List?) ?? []).contains(roomId)) {
            (members[email]?['rooms'] as List).add(roomId);
          }
        }
      }

      return members.values.toList();
    } catch (e) {
      if (kDebugMode) {
        print('Error fetching all room members: $e');
      }
      return [];
    }
  }

  List<RoomMessage> getMessages(String roomId) {
    final messages = _messagesByRoomId[roomId] ?? <RoomMessage>[];
    final sorted = List<RoomMessage>.from(messages)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return sorted;
  }

  Future<void> ensureAllRoomsLoaded() async {
    if (_hasLoadedAllRooms) {
      return;
    }

    // Always load the hardcoded template rooms
    for (final roomId in _roomTitlesById.keys) {
      if (!_membersByRoomId.containsKey(roomId)) {
        _membersByRoomId[roomId] = <RoomMember>[];
      }
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _hasLoadedAllRooms = true;
      notifyListeners();
      return;
    }

    try {
      // Load all rooms from Firebase
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .get();

      for (final doc in snapshot.docs) {
        final roomId = doc.id;
        final data = doc.data();
        _applyRoomMetadata(roomId, data);

        // Refresh members so all clients see the same shared room state.
        await refreshRoomMembers(roomId);
      }

      _hasLoadedAllRooms = true;
      notifyListeners();
    } catch (e) {
      if (kDebugMode) {
        print('Error loading all rooms: $e');
      }
      // Allow retry after transient failures.
      _hasLoadedAllRooms = false;
      notifyListeners();
    }
  }

  Future<void> refreshAllRooms() async {
    _hasLoadedAllRooms = false;
    _membersByRoomId.clear();
    _roomTitlesById.clear();
    _roomCreatorsById.clear();
    _callActiveByRoomId.clear();
    notifyListeners();

    await ensureAllRoomsLoaded();
  }

  Future<void> ensureUserRoomsLoaded(String userEmail) async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      // Find all rooms this user is a member of
      final roomsSnapshot = await FirebaseFirestore.instance
          .collectionGroup('members')
          .where('email', isEqualTo: userEmail.trim().toLowerCase())
          .get();

      // Extract unique room IDs and load each one
      final roomIds = <String>{};
      for (final doc in roomsSnapshot.docs) {
        // The path is: rooms/{roomId}/members/{userId}
        final roomId = doc.reference.parent.parent?.id;
        if (roomId != null) {
          roomIds.add(roomId);
        }
      }

      // Load metadata for each room
      for (final roomId in roomIds) {
        try {
          final roomDoc = await FirebaseFirestore.instance
              .collection('rooms')
              .doc(roomId)
              .get();

          if (roomDoc.exists) {
            _applyRoomMetadata(roomId, roomDoc.data() ?? <String, dynamic>{});
            await refreshRoomMembers(roomId);
            await ensureMessagesLoaded(roomId);
          }
        } catch (_) {
          // Continue if room data fetch fails
        }
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error loading user rooms: $e');
      }
    }
  }

  Future<void> ensureRoomLoaded(String roomId) async {
    if (_membersByRoomId.containsKey(roomId)) {
      await ensureMessagesLoaded(roomId);
      return;
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _membersByRoomId[roomId] = <RoomMember>[];
      _messagesByRoomId[roomId] = _messagesByRoomId[roomId] ?? <RoomMessage>[];
      _callActiveByRoomId[roomId] = _callActiveByRoomId[roomId] ?? false;
      notifyListeners();
      await ensureMessagesLoaded(roomId);
      return;
    }

    if (_loadingRoomIds.contains(roomId)) {
      return;
    }

    _loadingRoomIds.add(roomId);
    try {
      await refreshRoomMembers(roomId);
      await ensureMessagesLoaded(roomId);
    } finally {
      _loadingRoomIds.remove(roomId);
    }
  }

  Future<void> ensureMessagesLoaded(String roomId) async {
    if (_messageSubscriptions.containsKey(roomId)) {
      return;
    }

    if (!AppAuthService.instance.isFirebaseEnabled) {
      _messagesByRoomId[roomId] = _messagesByRoomId[roomId] ?? <RoomMessage>[];
      notifyListeners();
      return;
    }

    if (_loadingMessageRooms.contains(roomId)) {
      return;
    }

    _loadingMessageRooms.add(roomId);
    try {
      final subscription = FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .orderBy('createdAt')
          .snapshots()
          .listen((snapshot) {
            final currentUserEmail = AppAuthService.instance.currentUserEmail
                ?.trim()
                .toLowerCase();
            final messages = snapshot.docs
                .map((doc) {
                  final data = doc.data();
                  final senderEmail = (data['senderEmail'] as String? ?? '')
                      .trim()
                      .toLowerCase();
                  return RoomMessage(
                    id: doc.id,
                    roomId: roomId,
                    senderEmail: senderEmail,
                    senderName: (data['senderName'] as String? ?? 'Student')
                        .trim(),
                    text: (data['text'] as String? ?? '').trim(),
                    createdAt:
                        (data['createdAt'] as Timestamp?)?.toDate() ??
                        DateTime.now(),
                    isCurrentUser:
                        currentUserEmail != null &&
                        senderEmail == currentUserEmail,
                    imageBase64: data['imageBase64'] as String?,
                    fileBase64: data['fileBase64'] as String?,
                    fileName: data['fileName'] as String?,
                  );
                })
                .where((message) => message.text.isNotEmpty)
                .toList();

            _messagesByRoomId[roomId] = messages;
            notifyListeners();
          });

      await _messageSubscriptions[roomId]?.cancel();
      _messageSubscriptions[roomId] = subscription;
    } catch (_) {
      _messagesByRoomId[roomId] = _messagesByRoomId[roomId] ?? <RoomMessage>[];
      notifyListeners();
    } finally {
      _loadingMessageRooms.remove(roomId);
    }
  }

  Future<void> refreshRoomMembers(String roomId) async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId)
          .collection('members')
          .get();

      final members = snapshot.docs
          .map((doc) {
            final data = doc.data();
            return RoomMember(
              email: (data['email'] as String? ?? '').trim().toLowerCase(),
              name: (data['name'] as String? ?? '').trim(),
              online: data['online'] as bool? ?? true,
            );
          })
          .where((member) => member.email.isNotEmpty)
          .toList();

      _membersByRoomId[roomId] = members;
      notifyListeners();
    } catch (_) {
      _membersByRoomId[roomId] = _membersByRoomId[roomId] ?? <RoomMember>[];
      notifyListeners();
    }
  }

  Future<String?> createRoom({
    required String title,
    required String description,
    required String creatorEmail,
    required String creatorName,
  }) async {
    final roomId = roomIdFromTitle(title);
    if (_membersByRoomId.containsKey(roomId) ||
        _roomTitlesById.containsKey(roomId)) {
      // Room already exists
      return null;
    }

    if (AppAuthService.instance.isFirebaseEnabled) {
      try {
        final existingRoom = await FirebaseFirestore.instance
            .collection('rooms')
            .doc(roomId)
            .get();

        if (existingRoom.exists) {
          _applyRoomMetadata(
            roomId,
            existingRoom.data() ?? <String, dynamic>{},
          );
          await refreshRoomMembers(roomId);
          notifyListeners();
          return null;
        }
      } catch (_) {
        // Continue with local-first creation path if this check fails.
      }
    }

    final normalizedEmail = _normalizeEmail(creatorEmail);
    final displayName = creatorName.trim().isEmpty
        ? normalizedEmail.split('@').first
        : creatorName.trim();

    // Add locally first
    _membersByRoomId[roomId] = <RoomMember>[
      RoomMember(email: normalizedEmail, name: displayName, online: true),
    ];
    _messagesByRoomId[roomId] = <RoomMessage>[];
    _roomTitlesById[roomId] = title.trim();
    _roomCreatorsById[roomId] = normalizedEmail;
    _callActiveByRoomId[roomId] = false;
    notifyListeners();

    // Persist to Firebase if enabled
    if (AppAuthService.instance.isFirebaseEnabled) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        try {
          final roomRef = FirebaseFirestore.instance
              .collection('rooms')
              .doc(roomId);
          await roomRef.set({
            'title': title.trim(),
            'description': description.trim(),
            'creatorEmail': normalizedEmail,
            'creatorName': displayName,
            'callActive': false,
            'createdAt': FieldValue.serverTimestamp(),
            'updatedAt': FieldValue.serverTimestamp(),
          });

          await roomRef.collection('members').doc(user.uid).set({
            'email': normalizedEmail,
            'name': displayName,
            'online': true,
            'joinedAt': FieldValue.serverTimestamp(),
          });
        } catch (_) {
          // Keep local room creation if remote write fails
        }
      }
    }

    return roomId;
  }

  Future<void> joinRoom({
    required String roomId,
    required String roomTitle,
    required String userEmail,
    required String userDisplayName,
  }) async {
    await setRoomPresence(
      roomId: roomId,
      roomTitle: roomTitle,
      userEmail: userEmail,
      userDisplayName: userDisplayName,
      online: true,
    );

    await ensureMessagesLoaded(roomId);
  }

  Future<void> setRoomPresence({
    required String roomId,
    required String roomTitle,
    required String userEmail,
    required String userDisplayName,
    required bool online,
  }) async {
    final normalizedEmail = _normalizeEmail(userEmail);
    final displayName = userDisplayName.trim().isEmpty
        ? normalizedEmail.split('@').first
        : userDisplayName.trim();

    final members = List<RoomMember>.from(
      _membersByRoomId[roomId] ?? <RoomMember>[],
    );
    final existingIndex = members.indexWhere((m) => m.email == normalizedEmail);
    if (existingIndex < 0) {
      members.add(
        RoomMember(email: normalizedEmail, name: displayName, online: online),
      );
    } else {
      members[existingIndex] = RoomMember(
        email: normalizedEmail,
        name: displayName,
        online: online,
      );
    }

    _membersByRoomId[roomId] = members;
    notifyListeners();

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      final roomRef = FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId);
      await roomRef.set({
        'title': roomTitle,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await roomRef.collection('members').doc(user.uid).set({
        'email': normalizedEmail,
        'name': displayName,
        'online': online,
        'lastActiveAt': FieldValue.serverTimestamp(),
        'joinedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      await refreshRoomMembers(roomId);
    } catch (_) {
      // Keep local room membership if remote write fails.
    }
  }

  Future<void> setCallActive({
    required String roomId,
    required String roomTitle,
    required bool active,
  }) async {
    _callActiveByRoomId[roomId] = active;
    _roomTitlesById[roomId] = roomTitle.trim();
    notifyListeners();

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    try {
      await FirebaseFirestore.instance.collection('rooms').doc(roomId).set({
        'title': roomTitle.trim(),
        'callActive': active,
        'updatedAt': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    } catch (_) {
      // Keep local state if remote write fails.
    }
  }

  Future<void> sendMessage({
    required String roomId,
    required String text,
    required String senderEmail,
    required String senderName,
    String? imageBase64,
    String? fileBase64,
    String? fileName,
  }) async {
    final normalizedEmail = _normalizeEmail(senderEmail);
    final displayName = senderName.trim().isEmpty
        ? normalizedEmail.split('@').first
        : senderName.trim();

    final message = RoomMessage(
      id: 'local-message-${_messageIdCounter++}',
      roomId: roomId,
      senderEmail: normalizedEmail,
      senderName: displayName,
      text: text.trim(),
      createdAt: DateTime.now(),
      isCurrentUser: true,
      imageBase64: imageBase64,
      fileBase64: fileBase64,
      fileName: fileName,
    );

    final messages = List<RoomMessage>.from(
      _messagesByRoomId[roomId] ?? <RoomMessage>[],
    )..add(message);
    _messagesByRoomId[roomId] = messages;
    notifyListeners();

    if (!AppAuthService.instance.isFirebaseEnabled) {
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      await FirebaseFirestore.instance
          .collection('rooms')
          .doc(roomId)
          .collection('messages')
          .add({
            'senderEmail': normalizedEmail,
            'senderName': displayName,
            'text': message.text,
            'createdAt': FieldValue.serverTimestamp(),
            'imageBase64': imageBase64,
            'fileBase64': fileBase64,
            'fileName': fileName,
          });
    } catch (_) {
      // Keep local message if remote write fails.
    }
  }

  void resetForUserChange() {
    _hasLoadedAllRooms = false;
    _membersByRoomId.clear();
    _roomTitlesById.clear();
    _roomCreatorsById.clear();
    _callActiveByRoomId.clear();
    _messagesByRoomId.clear();
    _loadingRoomIds.clear();
    _loadingMessageRooms.clear();
    // Cancel all message subscriptions
    for (final subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();
    _messageIdCounter = 0;
    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting() {
    _membersByRoomId
      ..clear()
      ..addAll(<String, List<RoomMember>>{
        'advanced-thermodynamics': <RoomMember>[
          const RoomMember(
            email: 'aisha.khan@student.com',
            name: 'Aisha Khan',
            online: true,
          ),
          const RoomMember(
            email: 'noah.smith@student.com',
            name: 'Noah Smith',
            online: true,
          ),
        ],
        'architecture-theory': <RoomMember>[
          const RoomMember(
            email: 'maria.garcia@student.com',
            name: 'Maria Garcia',
            online: true,
          ),
        ],
      });
    _loadingRoomIds.clear();
    _loadingMessageRooms.clear();
    _roomCreatorsById.clear();
    _callActiveByRoomId.clear();
    for (final subscription in _messageSubscriptions.values) {
      subscription.cancel();
    }
    _messageSubscriptions.clear();
    _messagesByRoomId
      ..clear()
      ..addAll(<String, List<RoomMessage>>{
        'advanced-thermodynamics': <RoomMessage>[
          RoomMessage(
            id: 'demo-message-1',
            roomId: 'advanced-thermodynamics',
            senderEmail: 'aisha.khan@student.com',
            senderName: 'Aisha Khan',
            text: 'I can share a summary of the exam topics later today.',
            createdAt: DateTime(2026, 4, 12, 8, 30),
            isCurrentUser: false,
          ),
          RoomMessage(
            id: 'demo-message-2',
            roomId: 'advanced-thermodynamics',
            senderEmail: 'noah.smith@student.com',
            senderName: 'Noah Smith',
            text: 'I am reviewing entropy and heat transfer now.',
            createdAt: DateTime(2026, 4, 12, 8, 42),
            isCurrentUser: false,
          ),
        ],
        'architecture-theory': <RoomMessage>[
          RoomMessage(
            id: 'demo-message-3',
            roomId: 'architecture-theory',
            senderEmail: 'maria.garcia@student.com',
            senderName: 'Maria Garcia',
            text: 'The reading notes are in the shared folder.',
            createdAt: DateTime(2026, 4, 12, 9),
            isCurrentUser: false,
          ),
        ],
      });
    _messageIdCounter = 0;
    notifyListeners();
  }
}
