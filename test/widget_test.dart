import 'package:flutter_test/flutter_test.dart';

import 'package:study_buddy/app/study_buddy_app.dart';
import 'package:study_buddy/services/app_auth_service.dart';
import 'package:study_buddy/services/file_service.dart';
import 'package:study_buddy/services/focus_session_service.dart';
import 'package:study_buddy/services/notes_service.dart';
import 'package:study_buddy/services/room_service.dart';
import 'package:study_buddy/services/task_service.dart';
import 'package:study_buddy/services/user_profile_service.dart';

void main() {
  setUp(() async {
    await AppAuthService.instance.signOut();
    UserProfileService.instance.resetForTesting();
    TaskService.instance.resetForTesting();
    FocusSessionService.instance.resetForTesting();
    NotesService.instance.resetForTesting();
    RoomService.instance.resetForTesting();
    FileService.instance.resetForTesting();
  });

  testWidgets('starts on splash and then lands on login', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudyBuddyApp());

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);
    expect(find.text('Login'), findsOneWidget);
    expect(find.text('Admin Dashboard'), findsNothing);
  });

  testWidgets('does not auto-open the admin dashboard', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const StudyBuddyApp());
    await tester.pump(const Duration(milliseconds: 1600));
    await tester.pumpAndSettle();

    expect(find.text('Admin Dashboard'), findsNothing);
    expect(find.text('Welcome Back'), findsOneWidget);
  });
}
