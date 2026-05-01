import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/focus_session_service.dart';
import '../services/notes_service.dart';
import 'notes_folder_page.dart';

class AcademicReviewPage extends StatelessWidget {
  const AcademicReviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Academic Review'),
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
      ),
      body: AnimatedBuilder(
        animation: FocusSessionService.instance,
        builder: (context, _) {
          final sessions = FocusSessionService.instance.getSessions(email);
          final totalMinutes = sessions.fold<int>(
            0,
            (sum, session) => sum + session.durationMinutes,
          );

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              const Text('Academic Review', style: AppTypography.displayLarge),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Reflect on your intellectual journey. Every focused hour is a seed for future mastery.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text('TOTAL FOCUS', style: AppTypography.labelSmall),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${(totalMinutes / 60).toStringAsFixed(1)} hours',
                      style: AppTypography.displayMedium,
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      '${sessions.length} completed sessions',
                      style: AppTypography.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              const Text('Recent Sessions', style: AppTypography.headlineSmall),
              const SizedBox(height: AppSpacing.sm),
              if (sessions.isEmpty)
                const Text(
                  'No sessions yet. Start a timer to generate your review.',
                )
              else
                ...sessions
                    .take(8)
                    .map(
                      (session) => ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: const CircleAvatar(
                          child: Icon(Icons.timer_outlined),
                        ),
                        title: Text(session.subject),
                        subtitle: Text(
                          '${session.durationMinutes} min focused',
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }
}

class ScholarlyVaultPage extends StatelessWidget {
  const ScholarlyVaultPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Scholarly Vault'),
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
      ),
      body: AnimatedBuilder(
        animation: NotesService.instance,
        builder: (context, _) {
          final folders = NotesService.instance.getFolders(email);
          final allNotes = <StudyNote>[];
          for (final folder in folders) {
            allNotes.addAll(NotesService.instance.getNotes(email, folder.id));
          }

          allNotes.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));

          return ListView(
            padding: const EdgeInsets.all(AppSpacing.lg),
            children: <Widget>[
              const Text(
                'The Scholarly Vault',
                style: AppTypography.displayLarge,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                readOnly: true,
                onTap: () {},
                decoration: InputDecoration(
                  hintText: 'Search your archives...',
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              Row(
                children: <Widget>[
                  const Text(
                    'Subject Vaults',
                    style: AppTypography.headlineSmall,
                  ),
                  const Spacer(),
                  TextButton(onPressed: () {}, child: const Text('View all')),
                ],
              ),
              const SizedBox(height: AppSpacing.sm),
              ...folders.map(
                (folder) => Container(
                  margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: ListTile(
                    tileColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    leading: CircleAvatar(
                      backgroundColor: folder.color.withValues(alpha: 0.16),
                      child: Icon(Icons.folder, color: folder.color),
                    ),
                    title: Text(folder.name, style: AppTypography.titleSmall),
                    subtitle: Text(
                      '${NotesService.instance.getNotes(email, folder.id).length} notes',
                    ),
                    trailing: const Icon(Icons.chevron_right),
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
              const SizedBox(height: AppSpacing.md),
              const Text(
                'Recent Scholarly Artifacts',
                style: AppTypography.headlineSmall,
              ),
              const SizedBox(height: AppSpacing.sm),
              if (allNotes.isEmpty)
                const Text('No notes yet. Add your first note in any folder.')
              else
                ...allNotes
                    .take(6)
                    .map(
                      (note) => Container(
                        margin: const EdgeInsets.only(bottom: AppSpacing.xs),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: ListTile(
                          title: Text(
                            note.title,
                            style: AppTypography.titleSmall,
                          ),
                          subtitle: Text(
                            note.body,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.more_vert),
                        ),
                      ),
                    ),
            ],
          );
        },
      ),
    );
  }
}
