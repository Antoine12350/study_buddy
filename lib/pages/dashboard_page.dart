import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../app/router/app_routes.dart';
import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/focus_session_service.dart';
import '../services/notes_service.dart';
import '../services/room_service.dart';
import '../services/task_service.dart';
import '../services/user_profile_service.dart';
import 'explore_rooms_page.dart';
import 'notes_folder_page.dart';
import 'notes_folders_page.dart';
import 'quiz_page.dart';
import 'room_detail_page.dart';
import 'search_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, required this.userEmail, this.userName});

  final String userEmail;
  final String? userName;

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileService.instance.getProfile(userEmail);
    final displayName = (userName?.trim().isNotEmpty ?? false)
        ? userName!.trim()
        : (profile?.name.trim().isNotEmpty ?? false)
        ? profile!.name.trim()
        : userEmail.split('@').first;

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8FAFB), Color(0xFFEFF6F8)],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Professional Header Section
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0D4A5C), Color(0xFF1B6B82)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF0D4A5C).withValues(alpha: 0.15),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Hello, $displayName',
                              style: AppTypography.headlineSmall.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Ready to crush your goals today?',
                              style: AppTypography.bodyMedium.copyWith(
                                color: Colors.white.withValues(alpha: 0.9),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        width: 60,
                        height: 60,
                        decoration: BoxDecoration(
                          color: const Color(0xFF06D6A0).withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: const Color(0xFF06D6A0),
                            width: 2,
                          ),
                        ),
                        child: Center(
                          child: IconButton(
                            icon: const Icon(
                              Icons.search,
                              color: Color(0xFF06D6A0),
                              size: 24,
                            ),
                            onPressed: () {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => const SearchPage(),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                // Profile Card
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: const Color(0xFF06D6A0).withValues(alpha: 0.3),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.05),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            'Your Profile',
                            style: AppTypography.titleLarge.copyWith(
                              color: const Color(0xFF0D4A5C),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Spacer(),
                          TextButton.icon(
                            onPressed: () {
                              context.pushNamed(AppRoutes.editProfileName);
                            },
                            icon: const Icon(
                              Icons.edit,
                              color: Color(0xFF06D6A0),
                            ),
                            label: const Text(
                              'Edit',
                              style: TextStyle(
                                color: Color(0xFF06D6A0),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        profile?.school ?? 'School not set',
                        style: AppTypography.bodyMedium.copyWith(
                          color: const Color(0xFF1B6B82),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: (profile?.subjects.isNotEmpty ?? false)
                            ? profile!.subjects
                                  .map(
                                    (subject) => Chip(
                                      label: Text(subject),
                                      backgroundColor: const Color(
                                        0xFF06D6A0,
                                      ).withValues(alpha: 0.2),
                                      labelStyle: const TextStyle(
                                        color: Color(0xFF0D4A5C),
                                        fontWeight: FontWeight.w600,
                                      ),
                                      visualDensity: VisualDensity.compact,
                                    ),
                                  )
                                  .toList()
                            : [
                                Chip(
                                  label: const Text('Add your subjects'),
                                  backgroundColor: const Color(
                                    0xFF06D6A0,
                                  ).withValues(alpha: 0.2),
                                  labelStyle: const TextStyle(
                                    color: Color(0xFF0D4A5C),
                                    fontWeight: FontWeight.w600,
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                _sectionTitle(context, 'Active Study Rooms', 'Explore all', () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ExploreRoomsPage()),
                  );
                }),
                const SizedBox(height: 8),
                AnimatedBuilder(
                  animation: RoomService.instance,
                  builder: (context, _) {
                    final rooms = RoomService.instance.getRoomTitles();
                    final roomsList = rooms.entries.toList().take(2).toList();

                    if (roomsList.isEmpty) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        child: Center(
                          child: Text(
                            'No study rooms yet',
                            style: TextStyle(color: Colors.grey[600]),
                          ),
                        ),
                      );
                    }

                    return Column(
                      children: [
                        for (int i = 0; i < roomsList.length; i++) ...[
                          _roomCard(
                            context: context,
                            roomId: roomsList[i].key,
                            title: roomsList[i].value,
                            subtitle:
                                '${RoomService.instance.getMembers(roomsList[i].key).length} members',
                          ),
                          if (i < roomsList.length - 1)
                            const SizedBox(height: 12),
                        ],
                      ],
                    );
                  },
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: TaskService.instance,
                  builder: (context, _) {
                    final tasks = TaskService.instance.getUpcomingTasks(
                      userEmail,
                      limit: 3,
                    );

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF06D6A0).withValues(alpha: 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Upcoming Deadlines',
                                style: AppTypography.titleLarge.copyWith(
                                  color: const Color(0xFF0D4A5C),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  context.pushNamed(AppRoutes.plannerName);
                                },
                                child: const Text(
                                  'Open planner',
                                  style: TextStyle(
                                    color: Color(0xFF06D6A0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (tasks.isEmpty)
                            Text(
                              'No upcoming tasks yet. Add one in Planner.',
                              style: AppTypography.bodyMedium.copyWith(
                                color: const Color(0xFF1B6B82),
                              ),
                            )
                          else
                            ...tasks.map(
                              (task) => _TaskTile(
                                text: '${task.title} (${task.subject})',
                                completed: task.completed,
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: FocusSessionService.instance,
                  builder: (context, _) {
                    final sessions = FocusSessionService.instance.getSessions(
                      userEmail,
                    );
                    final weeklyMinutes = FocusSessionService.instance
                        .getWeeklyStudyMinutes(userEmail);

                    return Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: const Color(0xFF06D6A0).withValues(alpha: 0.2),
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                'Focus Timer',
                                style: AppTypography.titleLarge.copyWith(
                                  color: const Color(0xFF0D4A5C),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const Spacer(),
                              TextButton(
                                onPressed: () {
                                  context.pushNamed(AppRoutes.timerName);
                                },
                                child: const Text(
                                  'Open timer',
                                  style: TextStyle(
                                    color: Color(0xFF06D6A0),
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '$weeklyMinutes minutes studied this week',
                            style: const TextStyle(color: Colors.black54),
                          ),
                          const SizedBox(height: 8),
                          if (sessions.isEmpty)
                            const Text(
                              'Start a session to build your study streak.',
                              style: TextStyle(color: Colors.black54),
                            )
                          else
                            ...sessions
                                .take(3)
                                .map(
                                  (session) => ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    dense: true,
                                    leading: const Icon(Icons.timer_outlined),
                                    title: Text(session.subject),
                                    subtitle: Text(
                                      '${session.durationMinutes} min',
                                    ),
                                  ),
                                ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(height: 20),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    gradient: const LinearGradient(
                      colors: [Color(0xFF0A7F39), Color(0xFF0FC15C)],
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Master Organic Chemistry',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Ready for week 3? Let us revise now!',
                        style: TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => const QuizPage(
                                title: 'Master Organic Chemistry',
                              ),
                            ),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF0A7F39),
                        ),
                        child: const Text('Start Quiz'),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                AnimatedBuilder(
                  animation: NotesService.instance,
                  builder: (context, _) {
                    final folders = NotesService.instance.getFolders(userEmail);

                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(
                          context,
                          'Notes Library',
                          'See folders',
                          () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => const NotesFoldersPage(),
                              ),
                            );
                          },
                        ),
                        const SizedBox(height: 8),
                        if (folders.isEmpty)
                          const Text(
                            'No folders yet. Add some notes to get started.',
                          )
                        else
                          Row(
                            children: folders
                                .take(2)
                                .map(
                                  (folder) => Expanded(
                                    child: Padding(
                                      padding: const EdgeInsets.only(right: 10),
                                      child: _NoteFolderTile(
                                        name: folder.name,
                                        color: folder.color,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => NotesFolderPage(
                                                folderId: folder.id,
                                                name: folder.name,
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    ),
                                  ),
                                )
                                .toList(),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () async {
                      await AppAuthService.instance.signOut();
                      if (!context.mounted) {
                        return;
                      }
                      context.goNamed(AppRoutes.loginName);
                    },
                    child: const Text('Log out'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionTitle(
    BuildContext context,
    String title,
    String action,
    VoidCallback onTap,
  ) {
    return Row(
      children: [
        Text(
          title,
          style: AppTypography.titleLarge.copyWith(
            color: const Color(0xFF0D4A5C),
            fontWeight: FontWeight.bold,
          ),
        ),
        const Spacer(),
        TextButton(
          onPressed: onTap,
          child: Text(
            action,
            style: const TextStyle(
              color: Color(0xFF06D6A0),
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _roomCard({
    required BuildContext context,
    required String roomId,
    required String title,
    required String subtitle,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => RoomDetailPage(
              roomId: roomId,
              title: title,
              subtitle: subtitle,
            ),
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: const Color(0xFF06D6A0).withValues(alpha: 0.2),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 80,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                gradient: const LinearGradient(
                  colors: [Color(0xFF0D4A5C), Color(0xFF1B6B82)],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: AppTypography.titleLarge.copyWith(
                color: const Color(0xFF0D4A5C),
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: AppTypography.bodySmall.copyWith(
                color: const Color(0xFF1B6B82),
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => RoomDetailPage(
                        roomId: RoomService.instance.roomIdFromTitle(title),
                        title: title,
                        subtitle: subtitle,
                      ),
                    ),
                  );
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(70, 32),
                  backgroundColor: const Color(0xFF06D6A0),
                ),
                child: const Text('Join'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TaskTile extends StatelessWidget {
  const _TaskTile({required this.text, required this.completed});

  final String text;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            completed ? Icons.check_circle : Icons.radio_button_unchecked,
            color: completed ? const Color(0xFF0A9D46) : Colors.black38,
            size: 20,
          ),
          const SizedBox(width: 8),
          Text(text),
        ],
      ),
    );
  }
}

class _NoteFolderTile extends StatelessWidget {
  const _NoteFolderTile({
    required this.name,
    required this.color,
    required this.onTap,
  });

  final String name;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(Icons.description_outlined, color: color),
            ),
            const SizedBox(height: 10),
            Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}
