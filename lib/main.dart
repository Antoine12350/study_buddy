import 'package:flutter/material.dart';

import 'app/study_buddy_app.dart';
import 'services/activity_logger_service.dart';
import 'services/app_auth_service.dart';
import 'services/file_service.dart';
import 'services/user_profile_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await AppAuthService.instance.initialize();
  } catch (e, st) {
    debugPrint('Error initializing AppAuthService: $e\n$st');
  }

  try {
    await UserProfileService.instance.initialize();
  } catch (e, st) {
    debugPrint('Error initializing UserProfileService: $e\n$st');
  }

  try {
    await FileService.instance.initialize();
  } catch (e, st) {
    debugPrint('Error initializing FileService: $e\n$st');
  }

  // Initialize activity logger - graceful handling of permission errors
  try {
    await ActivityLoggerService.instance.initialize();
  } catch (e, st) {
    debugPrint('Note: Activity logging not available: $e\n$st');
    // App continues normally without activity logs
  }

  runApp(const StudyBuddyApp());
}
