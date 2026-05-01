import 'package:flutter/foundation.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:open_file/open_file.dart';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'app_auth_service.dart';
import 'activity_logger_service.dart';
import 'safe_change_notifier.dart';

class UploadedFile {
  const UploadedFile({
    required this.id,
    required this.filename,
    required this.uploaderEmail,
    required this.uploaderName,
    required this.uploadedAt,
    required this.fileSize,
    required this.fileType,
    required this.filePath,
    this.fileBytes,
    this.fileData,
  });

  final String id;
  final String filename;
  final String uploaderEmail;
  final String uploaderName;
  final DateTime uploadedAt;
  final int fileSize; // in bytes
  final String fileType; // pdf, doc, image, etc.
  final String filePath; // local path or URL (kept for compatibility)
  final List<int>? fileBytes; // File content for web/in-memory storage
  final String? fileData; // Base64 encoded file data stored in Firestore

  // Convert to JSON for persistence
  Map<String, dynamic> toJson() => {
    'id': id,
    'filename': filename,
    'uploaderEmail': uploaderEmail,
    'uploaderName': uploaderName,
    'uploadedAt': uploadedAt.toIso8601String(),
    'fileSize': fileSize,
    'fileType': fileType,
    'filePath': filePath,
  };

  // Create from JSON
  factory UploadedFile.fromJson(Map<String, dynamic> json) => UploadedFile(
    id: json['id'] as String,
    filename: json['filename'] as String,
    uploaderEmail: json['uploaderEmail'] as String,
    uploaderName: json['uploaderName'] as String,
    uploadedAt: DateTime.parse(json['uploadedAt'] as String),
    fileSize: json['fileSize'] as int,
    fileType: json['fileType'] as String,
    filePath: json['filePath'] as String,
  );
}

class FileService extends SafeChangeNotifier {
  FileService._();

  static final FileService instance = FileService._();

  final Map<String, List<UploadedFile>> _filesByEmail =
      <String, List<UploadedFile>>{};
  final List<UploadedFile> _allFiles = <UploadedFile>[];
  final Set<String> _loadingEmails = <String>{};
  final Random _random = Random();
  late SharedPreferences _prefs;
  static const String _filesStorageKey = 'study_buddy_uploaded_files';

  String _normalizeEmail(String email) => email.trim().toLowerCase();

  String _generateFileId() {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    // Avoid shift overflow differences on web that can turn the max into 0.
    final randomPart = _random.nextInt(0xFFFFFFFF).toRadixString(16);
    return 'file-$timestamp-$randomPart';
  }

  String _getFileType(String filename) {
    final extension = filename.split('.').last.toLowerCase();
    if (['pdf'].contains(extension)) return 'PDF';
    if (['doc', 'docx', 'txt'].contains(extension)) return 'Document';
    if (['jpg', 'jpeg', 'png', 'gif', 'bmp'].contains(extension))
      return 'Image';
    if (['mp4', 'avi', 'mov', 'mkv'].contains(extension)) return 'Video';
    if (['mp3', 'wav', 'aac'].contains(extension)) return 'Audio';
    if (['xls', 'xlsx', 'csv'].contains(extension)) return 'Spreadsheet';
    return 'File';
  }

  // Initialize FileService and load persisted files
  Future<void> initialize() async {
    _prefs = await SharedPreferences.getInstance();

    // Always try to load persisted files first from local storage
    await _loadPersistedFiles();

    // If Firebase is enabled and we have a user, try to sync with Firebase
    if (AppAuthService.instance.isFirebaseEnabled) {
      try {
        await ensureFilesLoaded();
      } catch (e) {
        if (kDebugMode) print('Error syncing files with Firebase: $e');
        // Local files will still be available
      }
    }
  }

  // Load files from local storage
  Future<void> _loadPersistedFiles() async {
    try {
      final jsonString = _prefs.getString(_filesStorageKey);
      if (jsonString != null && jsonString.isNotEmpty) {
        final jsonList = jsonDecode(jsonString) as List<dynamic>;
        final files = jsonList
            .map((item) => UploadedFile.fromJson(item as Map<String, dynamic>))
            .toList();

        _allFiles.clear();
        _allFiles.addAll(files);

        // Organize by uploader
        _filesByEmail.clear();
        for (final file in files) {
          final normalizedEmail = _normalizeEmail(file.uploaderEmail);
          if (!_filesByEmail.containsKey(normalizedEmail)) {
            _filesByEmail[normalizedEmail] = <UploadedFile>[];
          }
          _filesByEmail[normalizedEmail]!.add(file);
        }

        notifyListeners();
      }
    } catch (e) {
      if (kDebugMode) print('Error loading persisted files: $e');
    }
  }

  // Persist files to local storage
  Future<void> _persistFiles() async {
    try {
      final jsonList = _allFiles.map((file) => file.toJson()).toList();
      final jsonString = jsonEncode(jsonList);
      await _prefs.setString(_filesStorageKey, jsonString);
    } catch (e) {
      if (kDebugMode) print('Error persisting files: $e');
    }
  }

  List<UploadedFile> getAllFiles() {
    final sorted = List<UploadedFile>.from(_allFiles)
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    return sorted;
  }

  List<UploadedFile> getUserFiles(String email) {
    final normalizedEmail = _normalizeEmail(email);
    final files = _filesByEmail[normalizedEmail] ?? <UploadedFile>[];
    final sorted = List<UploadedFile>.from(files)
      ..sort((a, b) => b.uploadedAt.compareTo(a.uploadedAt));
    return sorted;
  }

  // Admin method to fetch ALL files from Firebase
  Future<List<UploadedFile>> getAllFilesFromFirebase() async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      return getAllFiles();
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('files')
          .orderBy('uploadedAt', descending: true)
          .get();

      final files = snapshot.docs
          .map((doc) {
            final data = doc.data();
            return UploadedFile(
              id: doc.id,
              filename: (data['filename'] as String? ?? '').trim(),
              uploaderEmail: (data['uploaderEmail'] as String? ?? '')
                  .trim()
                  .toLowerCase(),
              uploaderName: (data['uploaderName'] as String? ?? '').trim(),
              uploadedAt:
                  (data['uploadedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              fileSize: data['fileSize'] as int? ?? 0,
              fileType: (data['fileType'] as String? ?? 'File').trim(),
              filePath: (data['filePath'] as String? ?? '').trim(),
            );
          })
          .where((file) => file.filename.isNotEmpty)
          .toList();

      return files;
    } catch (e) {
      if (kDebugMode) print('Error fetching all files from Firebase: $e');
      return [];
    }
  }

  Future<bool> uploadFile({
    required String filename,
    required String uploaderEmail,
    required String uploaderName,
    required int fileSize,
    required String filePath,
    List<int>? fileBytes,
  }) async {
    final normalizedEmail = _normalizeEmail(uploaderEmail);
    final fileType = _getFileType(filename);
    final fileId = _generateFileId();

    // Check file size (max 1MB for Firestore document limit)
    const maxFileSize = 1024 * 1024; // 1MB
    const warningSize = 500 * 1024; // 500KB

    if (fileSize > maxFileSize) {
      debugPrint(
        '[FileService] ERROR: File too large ($fileSize bytes, max $maxFileSize)',
      );
      return false;
    }

    if (fileSize > warningSize) {
      debugPrint(
        '[FileService] WARNING: Large file ($fileSize bytes). May take longer to upload.',
      );
    }

    var fileDataBase64 = '';

    // Convert file bytes to base64 for storage in Firestore
    if (fileBytes != null && fileBytes.isNotEmpty) {
      try {
        debugPrint(
          '[FileService] Converting ${fileBytes.length} bytes to base64...',
        );
        fileDataBase64 = base64Encode(fileBytes);
        debugPrint(
          '[FileService] Base64 size: ${fileDataBase64.length} characters',
        );
      } catch (e) {
        debugPrint('[FileService] ERROR converting to base64: $e');
        return false;
      }
    } else {
      debugPrint('[FileService] WARNING: No file bytes provided for upload');
      return false;
    }

    final file = UploadedFile(
      id: fileId,
      filename: filename,
      uploaderEmail: normalizedEmail,
      uploaderName: uploaderName.trim().isEmpty
          ? normalizedEmail.split('@').first
          : uploaderName.trim(),
      uploadedAt: DateTime.now(),
      fileSize: fileSize,
      fileType: fileType,
      filePath: filename, // Just use filename as fallback
      fileBytes: fileBytes,
      fileData: fileDataBase64,
    );

    // Add to user's files
    if (!_filesByEmail.containsKey(normalizedEmail)) {
      _filesByEmail[normalizedEmail] = <UploadedFile>[];
    }
    _filesByEmail[normalizedEmail]!.add(file);

    // Add to all files
    _allFiles.add(file);
    notifyListeners();

    // Log activity
    try {
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.fileUploaded,
        description: 'File uploaded: $filename',
        metadata: {
          'filename': filename,
          'fileType': fileType,
          'fileSize': fileSize,
        },
      );
    } catch (e) {
      debugPrint('[FileService] Warning: Could not log activity: $e');
    }

    // Persist to Firebase Firestore if enabled
    if (AppAuthService.instance.isFirebaseEnabled) {
      try {
        final user = FirebaseAuth.instance.currentUser;
        if (user != null) {
          try {
            debugPrint('[FileService] Storing file data in Firestore...');
            await FirebaseFirestore.instance
                .collection('files')
                .doc(fileId)
                .set({
                  'filename': filename,
                  'uploaderEmail': normalizedEmail,
                  'uploaderName': file.uploaderName,
                  'uploadedAt': FieldValue.serverTimestamp(),
                  'fileSize': fileSize,
                  'fileType': fileType,
                  'filePath': filename,
                  'fileData': fileDataBase64, // Store base64 in Firestore
                  'uploadedBy': user.uid,
                });
            debugPrint('[FileService] File data saved to Firestore (base64)');
          } catch (e) {
            debugPrint(
              '[FileService] ERROR writing file data to Firestore: $e',
            );
            return false;
          }
        }
      } catch (e) {
        debugPrint('[FileService] ERROR in Firebase upload: $e');
        return false;
      }
    }

    // Persist files to local storage for offline access
    await _persistFiles();

    return true;
  }

  Future<void> ensureFilesLoaded() async {
    if (_allFiles.isNotEmpty) {
      return;
    }

    await refreshFiles();
  }

  /// Refresh the shared file list from Firestore.
  /// Keeps the current cache intact if the fetch fails.
  Future<void> refreshFiles() async {
    if (!AppAuthService.instance.isFirebaseEnabled) {
      notifyListeners();
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      return;
    }

    try {
      final snapshot = await FirebaseFirestore.instance
          .collection('files')
          .orderBy('uploadedAt', descending: true)
          .get();

      final files = snapshot.docs
          .map((doc) {
            final data = doc.data();
            final uploaderEmail = (data['uploaderEmail'] as String? ?? '')
                .trim()
                .toLowerCase();
            return UploadedFile(
              id: doc.id,
              filename: (data['filename'] as String? ?? '').trim(),
              uploaderEmail: uploaderEmail,
              uploaderName: (data['uploaderName'] as String? ?? '').trim(),
              uploadedAt:
                  (data['uploadedAt'] as Timestamp?)?.toDate() ??
                  DateTime.now(),
              fileSize: data['fileSize'] as int? ?? 0,
              fileType: (data['fileType'] as String? ?? 'File').trim(),
              filePath: (data['filePath'] as String? ?? '').trim(),
              fileData:
                  (data['fileData']
                      as String?), // Load base64 data from Firestore
            );
          })
          .where((file) => file.filename.isNotEmpty)
          .toList();

      _allFiles.clear();
      _allFiles.addAll(files);

      // Check for old files that need re-uploading
      final oldFiles = files
          .where((file) => !_isValidUrl(file.filePath))
          .toList();
      if (oldFiles.isNotEmpty) {
        debugPrint(
          '[FileService] WARNING: Found ${oldFiles.length} old files that need re-uploading:',
        );
        for (final file in oldFiles) {
          debugPrint(
            '[FileService]   - ${file.filename} (path: ${file.filePath})',
          );
        }
      }

      // Organize by uploader
      _filesByEmail.clear();
      for (final file in files) {
        if (!_filesByEmail.containsKey(file.uploaderEmail)) {
          _filesByEmail[file.uploaderEmail] = <UploadedFile>[];
        }
        _filesByEmail[file.uploaderEmail]!.add(file);
      }

      notifyListeners();
    } catch (e) {
      if (kDebugMode) print('Error loading files from Firestore: $e');
      notifyListeners();
    }
  }

  /// Clear the in-memory file cache and notify listeners.
  Future<void> clearLoadedFiles() async {
    _allFiles.clear();
    _filesByEmail.clear();
    notifyListeners();
  }

  /// Check if a file path is a valid Cloud Storage URL
  /// Old files uploaded before Cloud Storage integration will fail this check
  bool _isValidUrl(String path) {
    return path.startsWith('http://') || path.startsWith('https://');
  }

  /// Get list of old files that need re-uploading
  /// Returns files that don't have proper Cloud Storage URLs
  List<UploadedFile> getOldFilesNeedingReupload() {
    return _allFiles.where((file) => !_isValidUrl(file.filePath)).toList();
  }

  /// Delete an old file that has an invalid path
  Future<void> deleteOldFile(String fileId) async {
    try {
      final file = _allFiles.firstWhere((f) => f.id == fileId);

      if (_isValidUrl(file.filePath)) {
        debugPrint(
          '[FileService] ERROR: Cannot delete file with valid URL using deleteOldFile',
        );
        return;
      }

      // Remove from memory
      _allFiles.removeWhere((f) => f.id == fileId);
      for (final emailFiles in _filesByEmail.values) {
        emailFiles.removeWhere((f) => f.id == fileId);
      }
      notifyListeners();

      // Delete from Firestore
      if (AppAuthService.instance.isFirebaseEnabled) {
        try {
          await FirebaseFirestore.instance
              .collection('files')
              .doc(fileId)
              .delete();
          debugPrint(
            '[FileService] Deleted old file from Firestore: ${file.filename}',
          );
        } catch (e) {
          debugPrint(
            '[FileService] ERROR deleting old file from Firestore: $e',
          );
        }
      }

      await _persistFiles();
    } catch (e) {
      debugPrint('[FileService] ERROR deleting old file: $e');
    }
  }

  Future<bool> deleteFile(String fileId) async {
    final deletedFile =
        _allFiles.firstWhere(
              (f) => f.id == fileId,
              orElse: () => null as dynamic,
            )
            as UploadedFile?;

    _allFiles.removeWhere((f) => f.id == fileId);
    for (final files in _filesByEmail.values) {
      files.removeWhere((f) => f.id == fileId);
    }
    notifyListeners();

    // Log activity
    if (deletedFile != null) {
      await ActivityLoggerService.instance.logActivity(
        type: ActivityType.fileDeleted,
        description: 'File deleted: ${deletedFile.filename}',
        metadata: {'filename': deletedFile.filename, 'fileId': fileId},
      );
    }

    if (AppAuthService.instance.isFirebaseEnabled) {
      try {
        await FirebaseFirestore.instance
            .collection('files')
            .doc(fileId)
            .delete();
      } catch (_) {
        // Keep local deletion if remote delete fails
      }
    }

    // Persist deletion to local storage
    await _persistFiles();

    return true;
  }

  String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    if (bytes < 1024 * 1024 * 1024)
      return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(1)} GB';
  }

  /// Download a file from the given URL and save it to device storage
  /// Download a file from the given URL and save it to device storage
  /// For web: Opens the file directly in browser
  /// For mobile/desktop: Downloads to device downloads folder
  /// Download a file from Firestore storage (base64 encoded)
  /// For web: Creates a data URL and triggers download
  /// For mobile/desktop: Saves to device downloads folder
  Future<bool> downloadFile(String fileId, String filename) async {
    try {
      debugPrint('[FileService] Starting download: $filename (ID: $fileId)');

      if (filename.isEmpty) {
        debugPrint('[FileService] ERROR: Empty filename');
        return false;
      }

      // Find the file in memory first
      UploadedFile? fileRecord =
          _allFiles.firstWhere(
                (f) => f.id == fileId,
                orElse: () => null as dynamic,
              )
              as UploadedFile?;

      String? fileDataBase64;

      // If not in memory, try to fetch from Firestore
      if (fileRecord == null || fileRecord.fileData == null) {
        debugPrint(
          '[FileService] File not in memory, fetching from Firestore...',
        );
        if (!AppAuthService.instance.isFirebaseEnabled) {
          debugPrint(
            '[FileService] ERROR: Firebase disabled, cannot fetch from Firestore',
          );
          return false;
        }

        try {
          final doc = await FirebaseFirestore.instance
              .collection('files')
              .doc(fileId)
              .get();

          if (!doc.exists) {
            debugPrint('[FileService] ERROR: File not found in Firestore');
            return false;
          }

          final data = doc.data();
          fileDataBase64 = data?['fileData'] as String?;

          // Check if this is an old file without base64 data
          if (fileDataBase64 == null || fileDataBase64.isEmpty) {
            debugPrint(
              '[FileService] ERROR: File has no data. This is an old file uploaded before base64 support.',
            );
            debugPrint('[FileService] Old file detected: $filename');
            debugPrint(
              '[FileService] User must re-upload this file to use it.',
            );
            return false;
          }

          debugPrint('[FileService] File data retrieved from Firestore');
        } catch (e) {
          debugPrint('[FileService] ERROR fetching from Firestore: $e');
          return false;
        }
      } else {
        fileDataBase64 = fileRecord.fileData;
      }

      // Decode base64
      List<int> fileBytes;
      try {
        fileBytes = base64Decode(fileDataBase64!);
        debugPrint(
          '[FileService] Decoded ${fileBytes.length} bytes from base64',
        );
      } catch (e) {
        debugPrint('[FileService] ERROR decoding base64: $e');
        return false;
      }

      // Handle download based on platform
      if (kIsWeb) {
        await _downloadFileWeb(fileBytes, filename);
      } else {
        await _downloadFileNative(fileBytes, filename);
      }

      // Log activity
      try {
        await ActivityLoggerService.instance.logActivity(
          type: ActivityType.fileDownloaded,
          description: 'File downloaded: $filename',
          metadata: {'filename': filename, 'fileId': fileId},
        );
      } catch (e) {
        debugPrint('[FileService] Warning: Could not log activity: $e');
      }

      return true;
    } catch (e) {
      debugPrint('[FileService] ERROR: Unexpected error downloading file: $e');
      return false;
    }
  }

  /// Helper: Download file on web platform using data URL
  Future<void> _downloadFileWeb(List<int> fileBytes, String filename) async {
    try {
      debugPrint('[FileService] Web platform: Creating data URL for download');

      // Determine MIME type from filename
      final mimeType = _getMimeType(filename);
      final base64Data = base64Encode(fileBytes);
      final dataUrl = 'data:$mimeType;base64,$base64Data';

      // Try to launch as data URI
      final uri = Uri.parse(dataUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri);
        debugPrint('[FileService] Data URL launched for download');
      } else {
        debugPrint(
          '[FileService] WARNING: Could not launch data URL, trying alternative method',
        );
        // Fallback: open in new tab (browser will handle download prompt)
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (e) {
      debugPrint('[FileService] ERROR downloading on web: $e');
      rethrow;
    }
  }

  /// Helper: Download file on native platform (mobile/desktop)
  Future<void> _downloadFileNative(List<int> fileBytes, String filename) async {
    try {
      debugPrint('[FileService] Native platform: Saving to device');

      // Request permissions on Android/iOS
      if (Platform.isAndroid || Platform.isIOS) {
        final status = await Permission.storage.request();
        if (!status.isGranted) {
          debugPrint('[FileService] ERROR: Storage permission denied');
          throw Exception('Storage permission denied');
        }
      }

      // Get downloads directory
      final directory = await getDownloadsDirectory();
      if (directory == null) {
        debugPrint('[FileService] ERROR: Could not access downloads directory');
        throw Exception('Downloads directory not accessible');
      }

      final filepath = '${directory.path}/$filename';
      final file = File(filepath);

      // Write file
      await file.writeAsBytes(fileBytes);
      debugPrint('[FileService] File saved to: $filepath');

      // Verify file exists
      if (!await file.exists()) {
        throw Exception('File was not saved properly');
      }
    } catch (e) {
      debugPrint('[FileService] ERROR downloading on native: $e');
      rethrow;
    }
  }

  /// Helper: Get MIME type from filename
  String _getMimeType(String filename) {
    final ext = filename.toLowerCase().split('.').last;
    final mimeTypes = {
      'pdf': 'application/pdf',
      'txt': 'text/plain',
      'doc': 'application/msword',
      'docx':
          'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xlsx':
          'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      'xls': 'application/vnd.ms-excel',
      'ppt': 'application/vnd.ms-powerpoint',
      'pptx':
          'application/vnd.openxmlformats-officedocument.presentationml.presentation',
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'gif': 'image/gif',
      'webp': 'image/webp',
      'mp4': 'video/mp4',
      'mp3': 'audio/mpeg',
    };
    return mimeTypes[ext] ?? 'application/octet-stream';
  }

  /// Open a file using the native app or browser
  /// For web: Opens in new tab/window
  /// For mobile/desktop: Opens with native app
  /// Open a file from Firestore storage (base64 encoded)
  /// For web: Creates a data URL and opens in browser
  /// For mobile/desktop: Saves temp file and opens with native app
  Future<bool> openFile(String fileId, String filename) async {
    try {
      debugPrint('[FileService] Opening file: $filename (ID: $fileId)');

      if (filename.isEmpty) {
        debugPrint('[FileService] ERROR: Empty filename');
        return false;
      }

      // Find the file in memory first
      UploadedFile? fileRecord =
          _allFiles.firstWhere(
                (f) => f.id == fileId,
                orElse: () => null as dynamic,
              )
              as UploadedFile?;

      String? fileDataBase64;

      // If not in memory, try to fetch from Firestore
      if (fileRecord == null || fileRecord.fileData == null) {
        debugPrint(
          '[FileService] File not in memory, fetching from Firestore...',
        );
        if (!AppAuthService.instance.isFirebaseEnabled) {
          debugPrint(
            '[FileService] ERROR: Firebase disabled, cannot fetch from Firestore',
          );
          return false;
        }

        try {
          final doc = await FirebaseFirestore.instance
              .collection('files')
              .doc(fileId)
              .get();

          if (!doc.exists) {
            debugPrint('[FileService] ERROR: File not found in Firestore');
            return false;
          }

          final data = doc.data();
          fileDataBase64 = data?['fileData'] as String?;

          // Check if this is an old file without base64 data
          if (fileDataBase64 == null || fileDataBase64.isEmpty) {
            debugPrint(
              '[FileService] ERROR: File has no data. This is an old file uploaded before base64 support.',
            );
            debugPrint('[FileService] Old file detected: $filename');
            debugPrint(
              '[FileService] User must re-upload this file to use it.',
            );
            return false;
          }

          debugPrint('[FileService] File data retrieved from Firestore');
        } catch (e) {
          debugPrint('[FileService] ERROR fetching from Firestore: $e');
          return false;
        }
      } else {
        fileDataBase64 = fileRecord.fileData;
      }

      // Decode base64
      List<int> fileBytes;
      try {
        fileBytes = base64Decode(fileDataBase64!);
        debugPrint(
          '[FileService] Decoded ${fileBytes.length} bytes from base64',
        );
      } catch (e) {
        debugPrint('[FileService] ERROR decoding base64: $e');
        return false;
      }

      // Handle open based on platform
      if (kIsWeb) {
        await _openFileWeb(fileBytes, filename);
      } else {
        await _openFileNative(fileBytes, filename);
      }

      // Log activity
      try {
        await ActivityLoggerService.instance.logActivity(
          type: ActivityType.fileOpened,
          description: 'File opened: $filename',
          metadata: {'filename': filename, 'fileId': fileId},
        );
      } catch (e) {
        debugPrint('[FileService] Warning: Could not log activity: $e');
      }

      return true;
    } catch (e) {
      debugPrint('[FileService] ERROR: Unexpected error opening file: $e');
      return false;
    }
  }

  /// Helper: Open file on web platform
  /// Uses data URL to open file in browser
  /// PDFs/images display in browser, others may download
  Future<void> _openFileWeb(List<int> fileBytes, String filename) async {
    try {
      debugPrint('[FileService] Web platform: Opening file: $filename');

      final mimeType = _getMimeType(filename);
      final base64Data = base64Encode(fileBytes);
      final dataUrl = 'data:$mimeType;base64,$base64Data';

      debugPrint('[FileService] Opening file with data URL');
      final uri = Uri.parse(dataUrl);
      await launchUrl(uri, mode: LaunchMode.externalApplication);
      debugPrint('[FileService] File opened in new tab');
    } catch (e) {
      debugPrint('[FileService] ERROR opening on web: $e');
      rethrow;
    }
  }

  /// Helper: Open file on native platform (mobile/desktop)
  Future<void> _openFileNative(List<int> fileBytes, String filename) async {
    try {
      debugPrint('[FileService] Native platform: Saving temp file and opening');

      // Get a temporary directory
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/$filename');

      // Write file
      await tempFile.writeAsBytes(fileBytes);
      debugPrint('[FileService] Temp file created: ${tempFile.path}');

      // Open with native app using open_file package
      final result = await OpenFile.open(tempFile.path);

      if (result.type == ResultType.done) {
        debugPrint('[FileService] File opened successfully with native app');
      } else {
        debugPrint(
          '[FileService] WARNING: Could not open file. Type: ${result.type}, Message: ${result.message}',
        );
        throw Exception('Could not open file: ${result.message}');
      }
    } catch (e) {
      debugPrint('[FileService] ERROR opening on native: $e');
      rethrow;
    }
  }

  void resetForUserChange() {
    _allFiles.clear();
    _filesByEmail.clear();
    _loadingEmails.clear();
    notifyListeners();
  }

  @visibleForTesting
  void resetForTesting() {
    _filesByEmail.clear();
    _allFiles.clear();
    _loadingEmails.clear();
    notifyListeners();
  }
}
