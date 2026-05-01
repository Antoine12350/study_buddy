import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:go_router/go_router.dart';
import 'dart:io' show File;

import '../app/router/app_routes.dart';
import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/file_service.dart';
import '../services/focus_session_service.dart';
import '../services/notes_service.dart';
import '../services/room_service.dart';
import '../services/task_service.dart';
import '../services/user_profile_service.dart';
import '../utils/animations.dart';
import 'create_room_page.dart';
import 'notes_folder_page.dart';
import 'planner_flow_pages.dart';
import 'room_detail_page.dart';
import 'room_video_call_page.dart';
import 'upload_file_page.dart';

class MainShellPage extends StatefulWidget {
  const MainShellPage({super.key, required this.userEmail});

  final String userEmail;

  @override
  State<MainShellPage> createState() => _MainShellPageState();
}

class _MainShellPageState extends State<MainShellPage> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    _loadSharedData();
  }

  @override
  void didUpdateWidget(covariant MainShellPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.userEmail != widget.userEmail) {
      _loadSharedData();
    }
  }

  Future<void> _loadSharedData() async {
    await RoomService.instance.refreshAllRooms();
    await RoomService.instance.ensureUserRoomsLoaded(widget.userEmail);
    await FileService.instance.refreshFiles();
  }

  void _selectTab(int index) {
    if (index == 4 && RoomService.instance.getRoomTitles().isEmpty) {
      RoomService.instance.refreshAllRooms();
    }
    if (index == 5) {
      FileService.instance.refreshFiles();
    }

    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileService.instance.getProfile(widget.userEmail);
    final displayName = profile?.name.trim().isNotEmpty ?? false
        ? profile!.name.trim()
        : widget.userEmail.split('@').first;

    ImageProvider? avatarImage;
    final pic = profile?.profilePictureUrl;
    if (pic != null && pic.isNotEmpty) {
      final uri = Uri.tryParse(pic);
      if (uri != null && (uri.scheme == 'http' || uri.scheme == 'https')) {
        avatarImage = NetworkImage(pic);
      } else if (!kIsWeb &&
          ((uri != null && uri.scheme == 'file') || pic.startsWith('/'))) {
        final filePath = (uri != null && uri.scheme == 'file')
            ? uri.toFilePath()
            : pic;
        avatarImage = FileImage(File(filePath));
      } else if (pic.startsWith('http')) {
        avatarImage = NetworkImage(pic);
      }
    }

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0D4A5C),
        elevation: 0,
        flexibleSpace: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [Color(0xFF0D4A5C), Color(0xFF1B6B82)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
        ),
        title: Row(
          children: [
            const Icon(Icons.school, color: AppColors.white, size: 28),
            const SizedBox(width: 12),
            Text(
              'StudyBuddy',
              style: AppTypography.headlineMedium.copyWith(
                color: AppColors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: AppColors.white.withValues(alpha: 0.3),
                  backgroundImage: avatarImage,
                  child: avatarImage == null
                      ? Text(
                          displayName[0].toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 12),
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      displayName,
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Student',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.white.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
                const SizedBox(width: 16),
                PopupMenuButton<String>(
                  onSelected: (value) {
                    if (value == 'profile') {
                      context.pushNamed(AppRoutes.editProfileName);
                    } else if (value == 'logout') {
                      _handleLogout();
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'profile',
                      child: Row(
                        children: [
                          Icon(Icons.person, size: 20),
                          SizedBox(width: 12),
                          Text('Profile Settings'),
                        ],
                      ),
                    ),
                    const PopupMenuDivider(),
                    const PopupMenuItem(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout, size: 20, color: AppColors.danger),
                          SizedBox(width: 12),
                          Text(
                            'Sign Out',
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Icon(
                        Icons.more_vert,
                        color: AppColors.white.withValues(alpha: 0.8),
                        size: 24,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: <Widget>[
          _HomeTab(userEmail: widget.userEmail, onSelectTab: _selectTab),
          _PlannerTab(email: widget.userEmail),
          _TimerTab(email: widget.userEmail),
          _NotesTab(email: widget.userEmail),
          const _RoomsTab(),
          const _FilesTab(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: _selectTab,
        destinations: const <NavigationDestination>[
          NavigationDestination(icon: Icon(Icons.home_outlined), label: 'Home'),
          NavigationDestination(
            icon: Icon(Icons.event_note_outlined),
            label: 'Planner',
          ),
          NavigationDestination(
            icon: Icon(Icons.timer_outlined),
            label: 'Timer',
          ),
          NavigationDestination(
            icon: Icon(Icons.book_outlined),
            label: 'Notes',
          ),
          NavigationDestination(
            icon: Icon(Icons.groups_outlined),
            label: 'Rooms',
          ),
          NavigationDestination(
            icon: Icon(Icons.folder_outlined),
            label: 'Files',
          ),
        ],
      ),
    );
  }

  Future<void> _handleLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign Out'),
        content: const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: AppColors.danger),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await AppAuthService.instance.signOut();
      if (mounted) {
        context.go('/');
      }
    }
  }
}

class _HomeTab extends StatelessWidget {
  const _HomeTab({required this.userEmail, required this.onSelectTab});

  final String userEmail;
  final ValueChanged<int> onSelectTab;

  @override
  Widget build(BuildContext context) {
    final profile = UserProfileService.instance.getProfile(userEmail);
    final displayName = profile?.name.trim().isNotEmpty ?? false
        ? profile!.name.trim()
        : userEmail.split('@').first;

    // Get time greeting
    final hour = DateTime.now().hour;
    final greeting = hour < 12
        ? 'Good morning'
        : hour < 18
        ? 'Good afternoon'
        : 'Good evening';

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait(<Future<void>>[
            TaskService.instance.ensureTasksLoaded(userEmail),
            FocusSessionService.instance.ensureSessionsLoaded(userEmail),
            RoomService.instance.refreshAllRooms(),
            FileService.instance.refreshFiles(),
          ]);
        },
        child: CustomScrollView(
          slivers: [
            // Greeting section
            SliverToBoxAdapter(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppColors.deepGreen, AppColors.teal],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.white.withValues(
                            alpha: 0.2,
                          ),
                          child: Text(
                            displayName[0].toUpperCase(),
                            style: const TextStyle(
                              color: AppColors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '$greeting, $displayName',
                                style: AppTypography.headlineMedium.copyWith(
                                  color: AppColors.white,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile?.school ?? 'Ready to learn and grow',
                                style: AppTypography.bodySmall.copyWith(
                                  color: AppColors.mint,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    Container(
                      decoration: BoxDecoration(
                        color: AppColors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: AppColors.white.withValues(alpha: 0.2),
                          width: 1.5,
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Icon(
                            Icons.whatshot,
                            color: AppColors.warning,
                            size: 28,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Keep Your Momentum Going',
                                  style: AppTypography.labelLarge.copyWith(
                                    color: AppColors.mint,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Start a focus session and track your progress',
                                  style: AppTypography.bodySmall.copyWith(
                                    color: AppColors.white.withValues(
                                      alpha: 0.8,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Quick action cards
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 32, 16, 0),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Quick Access',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.deepGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      children: [
                        _QuickActionCard(
                          icon: Icons.timer_outlined,
                          title: 'Focus Timer',
                          subtitle: 'Start a session',
                          color: AppColors.deepGreen,
                          onTap: () => onSelectTab(2),
                        ),
                        _QuickActionCard(
                          icon: Icons.event_note_outlined,
                          title: 'Planner',
                          subtitle: 'Manage tasks',
                          color: const Color(0xFF2E7D32),
                          onTap: () => onSelectTab(1),
                        ),
                        _QuickActionCard(
                          icon: Icons.groups_outlined,
                          title: 'Study Rooms',
                          subtitle: 'Join or create',
                          color: AppColors.teal,
                          onTap: () => onSelectTab(4),
                        ),
                        _QuickActionCard(
                          icon: Icons.folder_outlined,
                          title: 'Files',
                          subtitle: 'View uploads',
                          color: const Color(0xFF5E35B1),
                          onTap: () => onSelectTab(5),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            // Additional info
            SliverPadding(
              padding: const EdgeInsets.all(16),
              sliver: SliverToBoxAdapter(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 16),
                    Text(
                      'Learning Toolkit',
                      style: AppTypography.headlineSmall.copyWith(
                        color: AppColors.deepGreen,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _ToolkitCard(
                      icon: Icons.book_outlined,
                      title: 'Notes',
                      description: 'Organize your thoughts and ideas',
                      onTap: () => onSelectTab(3),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _QuickActionCard extends StatelessWidget {
  const _QuickActionCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                color.withValues(alpha: 0.08),
                color.withValues(alpha: 0.04),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withValues(alpha: 0.2), width: 1.5),
          ),
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(12),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: AppTypography.labelLarge.copyWith(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ToolkitCard extends StatelessWidget {
  const _ToolkitCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.lightMint, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: AppColors.deepGreen.withValues(alpha: 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: AppColors.deepGreen.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                padding: const EdgeInsets.all(12),
                child: Icon(icon, color: AppColors.deepGreen, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: AppTypography.titleLarge.copyWith(
                        color: AppColors.deepGreen,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.arrow_forward,
                color: AppColors.deepGreen.withValues(alpha: 0.6),
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlannerTab extends StatelessWidget {
  const _PlannerTab({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: TaskService.instance,
        builder: (context, _) {
          final tasks = TaskService.instance.getTasks(email);

          return LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 620;

              return RefreshIndicator(
                onRefresh: () async {
                  await TaskService.instance.ensureTasksLoaded(email);
                },
                child: Stack(
                  children: <Widget>[
                    ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isCompact ? 12 : 16,
                        16,
                        96,
                      ),
                      children: <Widget>[
                        Text(
                          'My Daily Ledger',
                          style: isCompact
                              ? AppTypography.displayMedium
                              : AppTypography.displayLarge,
                        ),
                        const SizedBox(height: 14),
                        if (isCompact)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              FilledButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    FadeSlidePageRoute(
                                      page: const CreateTaskPage(),
                                    ),
                                  );
                                },
                                child: const Text('New Mission'),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: () {
                                  Navigator.push(
                                    context,
                                    FadeSlidePageRoute(
                                      page: const PlannerArchivePage(),
                                    ),
                                  );
                                },
                                child: const Text('Archive'),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: FilledButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      FadeSlidePageRoute(
                                        page: const CreateTaskPage(),
                                      ),
                                    );
                                  },
                                  child: const Text('New Mission'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      FadeSlidePageRoute(
                                        page: const PlannerArchivePage(),
                                      ),
                                    );
                                  },
                                  child: const Text('Archive'),
                                ),
                              ),
                            ],
                          ),
                        const SizedBox(height: 18),
                        if (tasks.isEmpty)
                          Text(
                            'No tasks yet. Add your first mission.',
                            style: AppTypography.bodyMedium,
                          )
                        else
                          ...tasks.asMap().entries.map(
                            (entry) => StaggeredListItem(
                              delay: Duration(milliseconds: entry.key * 50),
                              child: _TaskCard(
                                task: entry.value,
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    FadeSlidePageRoute(
                                      page: TaskDetailPage(task: entry.value),
                                    ),
                                  );
                                },
                                onToggle: () {
                                  TaskService.instance.toggleTask(
                                    email,
                                    entry.value.id,
                                  );
                                },
                              ),
                            ),
                          ),
                      ],
                    ),
                    Positioned(
                      right: 16,
                      bottom: 16,
                      child: FloatingActionButton.extended(
                        heroTag: 'create_task_fab',
                        onPressed: () {
                          Navigator.push(
                            context,
                            FadeSlidePageRoute(page: const CreateTaskPage()),
                          );
                        },
                        icon: const Icon(Icons.add),
                        label: const Text('Add task'),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class _TimerTab extends StatefulWidget {
  const _TimerTab({required this.email});

  final String email;

  @override
  State<_TimerTab> createState() => _TimerTabState();
}

class _TimerTabState extends State<_TimerTab> {
  final TextEditingController _subjectController = TextEditingController();
  final TextEditingController _durationController = TextEditingController(
    text: '25',
  );

  @override
  void initState() {
    super.initState();
    FocusSessionService.instance.ensureSessionsLoaded(widget.email);
  }

  @override
  void dispose() {
    _subjectController.dispose();
    _durationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isCompact = constraints.maxWidth < 620;

          return AnimatedBuilder(
            animation: FocusSessionService.instance,
            builder: (context, _) {
              final service = FocusSessionService.instance;
              final remaining = Duration(seconds: service.remainingSeconds);
              final subject = service.activeSubject ?? 'No active session';
              final isRunning = service.isRunning;
              final hasActiveSession = service.activeSubject != null;
              final sessions = service
                  .getSessions(widget.email)
                  .take(5)
                  .toList();

              return ListView(
                padding: EdgeInsets.all(isCompact ? 16 : 24),
                children: <Widget>[
                  Text(
                    'Focus Intent',
                    style: isCompact
                        ? AppTypography.displayMedium
                        : AppTypography.displayLarge,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: <Color>[AppColors.deepGreen, AppColors.teal],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Pomodoro Session',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Center(
                          child: Text(
                            _formatRemaining(remaining),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: isCompact ? 52 : 66,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Center(
                          child: Text(
                            subject,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white70),
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (isCompact)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: <Widget>[
                              ElevatedButton(
                                onPressed: isRunning
                                    ? service.pauseSession
                                    : (hasActiveSession
                                          ? service.resumeSession
                                          : null),
                                child: Text(
                                  isRunning
                                      ? 'Pause'
                                      : (hasActiveSession
                                            ? 'Resume'
                                            : 'Start first'),
                                ),
                              ),
                              const SizedBox(height: 10),
                              OutlinedButton(
                                onPressed: service.resetCurrentSession,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: Colors.white,
                                  side: const BorderSide(color: Colors.white),
                                ),
                                child: const Text('Reset'),
                              ),
                            ],
                          )
                        else
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: ElevatedButton(
                                  onPressed: isRunning
                                      ? service.pauseSession
                                      : (hasActiveSession
                                            ? service.resumeSession
                                            : null),
                                  child: Text(
                                    isRunning
                                        ? 'Pause'
                                        : (hasActiveSession
                                              ? 'Resume'
                                              : 'Start first'),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton(
                                  onPressed: service.resetCurrentSession,
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: const BorderSide(color: Colors.white),
                                  ),
                                  child: const Text('Reset'),
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Column(
                      children: <Widget>[
                        TextField(
                          controller: _subjectController,
                          decoration: const InputDecoration(
                            labelText: 'Study subject',
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          controller: _durationController,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Duration (minutes)',
                          ),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: () {
                              final duration =
                                  int.tryParse(
                                    _durationController.text.trim(),
                                  ) ??
                                  25;
                              FocusSessionService.instance.startSession(
                                email: widget.email,
                                subject: _subjectController.text,
                                durationMinutes: duration.clamp(1, 180),
                              );
                            },
                            child: const Text('Begin Focus Session'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text('Recent Sessions', style: AppTypography.headlineSmall),
                  const SizedBox(height: 10),
                  if (sessions.isEmpty)
                    Text(
                      'No completed sessions yet.',
                      style: AppTypography.bodyMedium,
                    )
                  else
                    ...sessions.map(
                      (session) => Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: _SessionTile(session: session),
                      ),
                    ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _formatRemaining(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final minutes = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }
}

class _NotesTab extends StatelessWidget {
  const _NotesTab({required this.email});

  final String email;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: NotesService.instance,
        builder: (context, _) {
          final folders = NotesService.instance.getFolders(email);
          final noteCount = folders.fold<int>(
            0,
            (sum, folder) =>
                sum + NotesService.instance.getNotes(email, folder.id).length,
          );

          return LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 620;

              return Stack(
                children: <Widget>[
                  ListView(
                    padding: EdgeInsets.fromLTRB(
                      16,
                      isCompact ? 12 : 16,
                      16,
                      96,
                    ),
                    children: <Widget>[
                      if (isCompact)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '📚 Archive of Accomplishments',
                              style: AppTypography.displayMedium,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your subject vaults and study materials',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        )
                      else
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              '📚 Archive of Accomplishments',
                              style: TextStyle(
                                fontSize: 42,
                                height: 1.05,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Your personal collection of organized study materials and subject vaults',
                              style: AppTypography.bodyMedium.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      const SizedBox(height: 20),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          Text(
                            'Subject Vaults',
                            style: AppTypography.headlineSmall,
                          ),
                          if (noteCount > 0)
                            Text(
                              '$noteCount notes',
                              style: AppTypography.bodySmall.copyWith(
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (folders.isEmpty)
                        Container(
                          padding: const EdgeInsets.all(48),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: Colors.grey[200]!,
                              width: 1.5,
                            ),
                          ),
                          child: Column(
                            children: <Widget>[
                              Icon(
                                Icons.folder_open_outlined,
                                size: 64,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 20),
                              Text(
                                'No subject vaults yet',
                                style: AppTypography.headlineSmall.copyWith(
                                  color: Colors.grey[700],
                                ),
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Create your first subject vault to organize your notes and study materials',
                                textAlign: TextAlign.center,
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textSecondary,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 24),
                              FilledButton.icon(
                                onPressed: () =>
                                    _showCreateFolderDialog(context),
                                icon: const Icon(Icons.add),
                                label: const Text('Create Folder'),
                              ),
                            ],
                          ),
                        )
                      else
                        ...folders.map(
                          (folder) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: GestureDetector(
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
                              child: Container(
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                ),
                                child: Row(
                                  children: <Widget>[
                                    CircleAvatar(
                                      backgroundColor: folder.color.withValues(
                                        alpha: 0.15,
                                      ),
                                      child: Icon(
                                        Icons.folder,
                                        color: folder.color,
                                      ),
                                    ),
                                    const SizedBox(width: 14),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Text(
                                            folder.name,
                                            style: AppTypography.headlineSmall,
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            '${NotesService.instance.getNotes(email, folder.id).length} note${NotesService.instance.getNotes(email, folder.id).length != 1 ? 's' : ''}',
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const Icon(
                                      Icons.chevron_right,
                                      color: AppColors.textTertiary,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: FloatingActionButton(
                      heroTag: 'create_note_fab',
                      onPressed: () {
                        if (folders.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Create a folder first'),
                            ),
                          );
                          return;
                        }
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => NotesFolderPage(
                              folderId: folders.first.id,
                              name: folders.first.name,
                            ),
                          ),
                        );
                      },
                      child: const Icon(Icons.add),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  static void _showCreateFolderDialog(BuildContext context) {
    final textController = TextEditingController();
    int selectedColor = 0xFF0A9D46; // Default green

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create New Folder'),
        content: StatefulBuilder(
          builder: (context, setState) => Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: textController,
                decoration: InputDecoration(
                  hintText: 'Folder name (e.g., "Mathematics")',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                maxLength: 30,
              ),
              const SizedBox(height: 16),
              Text(
                'Choose a color:',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children:
                    <int>[
                      0xFF0A9D46, // Green
                      0xFF1E7ED6, // Blue
                      0xFFE48B20, // Orange
                      0xFFD32F2F, // Red
                      0xFF7B1FA2, // Purple
                      0xFF0097A7, // Cyan
                    ].map((color) {
                      return GestureDetector(
                        onTap: () => setState(() => selectedColor = color),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: Color(color),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selectedColor == color
                                  ? Colors.black
                                  : Colors.grey[300]!,
                              width: selectedColor == color ? 3 : 1,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              final name = textController.text.trim();
              if (name.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a folder name')),
                );
                return;
              }

              final email = AppAuthService.instance.currentUserEmail ?? '';
              await NotesService.instance.addFolder(
                email: email,
                name: name,
                colorValue: selectedColor,
              );

              if (!context.mounted) return;
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Folder "$name" created!')),
              );
            },
            child: const Text('Create'),
          ),
        ],
      ),
    );
  }
}

class _RoomsTab extends StatelessWidget {
  const _RoomsTab();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: RoomService.instance,
        builder: (context, _) {
          final rooms = RoomService.instance.getRoomTitles().entries.toList();

          return LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 700;
              final headerSize = isCompact ? 30.0 : 42.0;

              return Stack(
                children: <Widget>[
                  RefreshIndicator(
                    onRefresh: RoomService.instance.refreshAllRooms,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        16,
                        isCompact ? 12 : 16,
                        16,
                        96,
                      ),
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: <Color>[
                                AppColors.deepGreen,
                                AppColors.teal,
                              ],
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(24),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              const Text(
                                'ROOMS & CALLS',
                                style: TextStyle(
                                  color: AppColors.mint,
                                  letterSpacing: 1.5,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  const Icon(
                                    Icons.forum_outlined,
                                    color: Colors.white,
                                    size: 30,
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      'Active Rooms',
                                      style: TextStyle(
                                        fontSize: headerSize,
                                        height: 1.08,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  _CountChip(label: '${rooms.length}'),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Create or join a room, then launch a live call from the same place.',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.86),
                                  fontSize: isCompact ? 14 : 15,
                                  height: 1.4,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),
                        if (rooms.isEmpty)
                          Padding(
                            padding: const EdgeInsets.all(32),
                            child: Column(
                              children: <Widget>[
                                Icon(
                                  Icons.meeting_room_outlined,
                                  size: 64,
                                  color: Colors.grey.shade400,
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No rooms yet',
                                  style: TextStyle(
                                    fontSize: 18,
                                    color: Colors.grey.shade600,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Create a room to get started',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey.shade500,
                                  ),
                                ),
                              ],
                            ),
                          )
                        else
                          ...rooms.asMap().entries.map((entry) {
                            final index = entry.key;
                            final roomId = entry.value.key;
                            final roomTitle = entry.value.value;
                            final members = RoomService.instance
                                .getMembers(roomId)
                                .length;
                            final subtitle =
                                '$members scholar${members != 1 ? 's' : ''} active';

                            return StaggeredListItem(
                              delay: Duration(milliseconds: index * 50),
                              child: Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.all(16),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: Colors.grey.shade200,
                                  ),
                                  boxShadow: <BoxShadow>[
                                    BoxShadow(
                                      color: Colors.black.withValues(
                                        alpha: 0.05,
                                      ),
                                      blurRadius: 12,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: LayoutBuilder(
                                  builder: (context, cardConstraints) {
                                    final cardCompact =
                                        cardConstraints.maxWidth < 520;

                                    final joinButton = SizedBox(
                                      width: cardCompact
                                          ? double.infinity
                                          : null,
                                      child: FilledButton.tonal(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            FadeSlidePageRoute(
                                              page: RoomDetailPage(
                                                roomId: roomId,
                                                title: roomTitle,
                                                subtitle: subtitle,
                                              ),
                                            ),
                                          );
                                        },
                                        child: const Text('Join'),
                                      ),
                                    );

                                    final callButton = SizedBox(
                                      width: cardCompact
                                          ? double.infinity
                                          : null,
                                      child: OutlinedButton.icon(
                                        onPressed: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) => RoomVideoCallPage(
                                                roomId: roomId,
                                                roomTitle: roomTitle,
                                              ),
                                            ),
                                          );
                                        },
                                        icon: const Icon(
                                          Icons.videocam_outlined,
                                          size: 18,
                                        ),
                                        label: const Text('Video call'),
                                      ),
                                    );

                                    return InkWell(
                                      borderRadius: BorderRadius.circular(22),
                                      onTap: () {
                                        Navigator.push(
                                          context,
                                          FadeSlidePageRoute(
                                            page: RoomDetailPage(
                                              roomId: roomId,
                                              title: roomTitle,
                                              subtitle: subtitle,
                                            ),
                                          ),
                                        );
                                      },
                                      child: Column(
                                        children: <Widget>[
                                          Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: <Widget>[
                                              Container(
                                                width: 52,
                                                height: 52,
                                                decoration: BoxDecoration(
                                                  color: AppColors.mint
                                                      .withValues(alpha: 0.22),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                ),
                                                child: const Icon(
                                                  Icons.groups_2_outlined,
                                                  color: AppColors.deepGreen,
                                                ),
                                              ),
                                              const SizedBox(width: 14),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: <Widget>[
                                                    Text(
                                                      roomTitle,
                                                      style: const TextStyle(
                                                        fontSize: 18,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                      maxLines: 2,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                    ),
                                                    const SizedBox(height: 6),
                                                    Wrap(
                                                      spacing: 8,
                                                      runSpacing: 8,
                                                      children: <Widget>[
                                                        _RoomMetaPill(
                                                          icon: Icons
                                                              .people_alt_outlined,
                                                          label:
                                                              '$members scholar${members != 1 ? 's' : ''}',
                                                        ),
                                                        const _RoomMetaPill(
                                                          icon: Icons
                                                              .wifi_tethering,
                                                          label: 'Live room',
                                                        ),
                                                      ],
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 14),
                                          Text(
                                            subtitle,
                                            style: AppTypography.bodySmall
                                                .copyWith(
                                                  color:
                                                      AppColors.textSecondary,
                                                ),
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                          const SizedBox(height: 14),
                                          if (cardCompact)
                                            Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.stretch,
                                              children: <Widget>[
                                                callButton,
                                                const SizedBox(height: 10),
                                                joinButton,
                                              ],
                                            )
                                          else
                                            Row(
                                              children: <Widget>[
                                                Expanded(child: callButton),
                                                const SizedBox(width: 10),
                                                Expanded(child: joinButton),
                                              ],
                                            ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            );
                          }),
                      ],
                    ),
                  ),
                  Positioned(
                    bottom: 16,
                    right: 16,
                    child: FloatingActionButton.extended(
                      heroTag: 'create_room_fab',
                      onPressed: () {
                        Navigator.push(
                          context,
                          FadeSlidePageRoute(page: const CreateRoomPage()),
                        );
                      },
                      icon: const Icon(Icons.add),
                      label: const Text('Create Room'),
                      backgroundColor: AppColors.deepGreen,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}

class _FilesTab extends StatefulWidget {
  const _FilesTab();

  @override
  State<_FilesTab> createState() => _FilesTabState();
}

class _FilesTabState extends State<_FilesTab> {
  @override
  void initState() {
    super.initState();
    FileService.instance.refreshFiles();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: AnimatedBuilder(
        animation: FileService.instance,
        builder: (context, _) {
          final files = FileService.instance.getAllFiles();

          return LayoutBuilder(
            builder: (context, constraints) {
              final isCompact = constraints.maxWidth < 620;

              return Stack(
                children: <Widget>[
                  ListView(
                    padding: EdgeInsets.all(isCompact ? 16 : 20),
                    children: <Widget>[
                      if (isCompact)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            const Text(
                              '📁 Files Library',
                              style: TextStyle(
                                fontSize: 30,
                                height: 1.1,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _CountChip(label: '${files.length} files'),
                          ],
                        )
                      else
                        Row(
                          children: <Widget>[
                            const Expanded(
                              child: Text(
                                '📁 Files Library',
                                style: TextStyle(
                                  fontSize: 42,
                                  height: 1.05,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            _CountChip(label: '${files.length}'),
                          ],
                        ),
                      const SizedBox(height: 16),
                      if (files.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Column(
                            children: <Widget>[
                              Icon(
                                Icons.folder_open_outlined,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'No files yet',
                                style: TextStyle(
                                  fontSize: 18,
                                  color: Colors.grey.shade600,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Be the first to share a file',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade500,
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        ...files.asMap().entries.map((entry) {
                          final index = entry.key;
                          final file = entry.value;

                          return StaggeredListItem(
                            delay: Duration(milliseconds: index * 50),
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(16),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: Colors.grey.shade200),
                                boxShadow: <BoxShadow>[
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.05),
                                    blurRadius: 8,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: LayoutBuilder(
                                builder: (context, cardConstraints) {
                                  final cardCompact =
                                      cardConstraints.maxWidth < 540;

                                  final meta = Wrap(
                                    spacing: 8,
                                    runSpacing: 8,
                                    children: <Widget>[
                                      _MetaPill(label: file.fileType),
                                      _MetaPill(
                                        label: FileService.instance
                                            .formatFileSize(file.fileSize),
                                      ),
                                    ],
                                  );

                                  final openButton = FilledButton.tonalIcon(
                                    onPressed: () async {
                                      final ok = await FileService.instance
                                          .openFile(file.id, file.filename);
                                      if (!context.mounted) return;
                                      if (ok) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Opened ${file.filename}',
                                            ),
                                          ),
                                        );
                                      } else {
                                        // Check if this is an old file
                                        final isOldFile =
                                            file.fileData == null ||
                                            file.fileData!.isEmpty;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isOldFile
                                                  ? '"${file.filename}" is an old file. Delete and re-upload to use it.'
                                                  : 'Could not open ${file.filename}. Check console for details.',
                                            ),
                                            duration: const Duration(
                                              seconds: 4,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.open_in_new),
                                    label: const Text('Open'),
                                  );

                                  final downloadButton = OutlinedButton.icon(
                                    onPressed: () async {
                                      final ok = await FileService.instance
                                          .downloadFile(file.id, file.filename);
                                      if (!context.mounted) return;
                                      if (ok) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Downloaded ${file.filename}',
                                            ),
                                          ),
                                        );
                                      } else {
                                        // Check if this is an old file
                                        final isOldFile =
                                            file.fileData == null ||
                                            file.fileData!.isEmpty;
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              isOldFile
                                                  ? '"${file.filename}" is an old file. Delete and re-upload to use it.'
                                                  : 'Could not download ${file.filename}. Check console for details.',
                                            ),
                                            duration: const Duration(
                                              seconds: 4,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.download_outlined),
                                    label: const Text('Download'),
                                  );

                                  return Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: <Widget>[
                                          Container(
                                            padding: const EdgeInsets.all(14),
                                            decoration: BoxDecoration(
                                              color: AppColors.deepGreen
                                                  .withValues(alpha: 0.15),
                                              borderRadius:
                                                  BorderRadius.circular(12),
                                            ),
                                            child: const Icon(
                                              Icons.insert_drive_file_outlined,
                                              color: AppColors.deepGreen,
                                              size: 28,
                                            ),
                                          ),
                                          const SizedBox(width: 14),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: <Widget>[
                                                Text(
                                                  file.filename,
                                                  style: AppTypography.bodyLarge
                                                      .copyWith(
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        color: AppColors
                                                            .textPrimary,
                                                      ),
                                                  maxLines: 2,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                                const SizedBox(height: 6),
                                                meta,
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                      const SizedBox(height: 12),
                                      Divider(
                                        color: Colors.grey.shade200,
                                        height: 1,
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        '👤 By ${file.uploaderName}',
                                        style: AppTypography.bodyMedium
                                            .copyWith(
                                              fontWeight: FontWeight.w600,
                                              color: AppColors.textPrimary,
                                            ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        file.uploaderEmail,
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 10),
                                      Text(
                                        _formatDate(file.uploadedAt),
                                        style: AppTypography.bodySmall.copyWith(
                                          color: AppColors.textSecondary,
                                        ),
                                      ),
                                      const SizedBox(height: 12),
                                      if (cardCompact)
                                        Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: <Widget>[
                                            openButton,
                                            const SizedBox(height: 10),
                                            downloadButton,
                                          ],
                                        )
                                      else
                                        Row(
                                          children: <Widget>[
                                            Expanded(child: openButton),
                                            const SizedBox(width: 10),
                                            Expanded(child: downloadButton),
                                          ],
                                        ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          );
                        }),
                      const SizedBox(height: 80),
                    ],
                  ),
                  Positioned(
                    right: 16,
                    bottom: 16,
                    child: FloatingActionButton.extended(
                      heroTag: 'upload_file_fab',
                      onPressed: () {
                        Navigator.push(
                          context,
                          FadeSlidePageRoute(page: const UploadFilePage()),
                        );
                      },
                      icon: const Icon(Icons.cloud_upload_outlined),
                      label: const Text('Upload'),
                      backgroundColor: AppColors.deepGreen,
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final difference = now.difference(date);

    if (difference.inSeconds < 60) {
      return 'just now';
    } else if (difference.inMinutes < 60) {
      return '${difference.inMinutes}m ago';
    } else if (difference.inHours < 24) {
      return '${difference.inHours}h ago';
    } else if (difference.inDays < 7) {
      return '${difference.inDays}d ago';
    } else {
      return '${date.month}/${date.day}/${date.year}';
    }
  }
}

class _TaskCard extends StatelessWidget {
  const _TaskCard({
    required this.task,
    required this.onTap,
    required this.onToggle,
  });

  final StudyTask task;
  final VoidCallback onTap;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: task.completed
            ? Border.all(color: AppColors.success)
            : Border.all(color: Colors.grey.shade200),
      ),
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        onTap: onTap,
        leading: Checkbox(value: task.completed, onChanged: (_) => onToggle()),
        title: Text(
          task.title,
          style: AppTypography.headlineSmall.copyWith(
            decoration: task.completed ? TextDecoration.lineThrough : null,
          ),
        ),
        subtitle: Text(
          '${task.subject} • Due ${task.dueAt.month}/${task.dueAt.day}/${task.dueAt.year}',
          style: AppTypography.bodySmall,
        ),
        trailing: const Icon(
          Icons.chevron_right,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({required this.session});

  final FocusSession session;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: <Widget>[
          const Icon(Icons.check_circle_outline, color: AppColors.success),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(session.subject, style: AppTypography.headlineSmall),
                const SizedBox(height: 4),
                Text(
                  '${session.durationMinutes} min',
                  style: AppTypography.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CountChip extends StatelessWidget {
  const _CountChip({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.deepGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: AppTypography.bodyLarge.copyWith(
          fontWeight: FontWeight.w700,
          color: AppColors.deepGreen,
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  const _MetaPill({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.lightMint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppColors.deepGreen,
        ),
      ),
    );
  }
}

class _RoomMetaPill extends StatelessWidget {
  const _RoomMetaPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: AppColors.lightMint,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: AppColors.deepGreen),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: AppColors.deepGreen,
            ),
          ),
        ],
      ),
    );
  }
}
