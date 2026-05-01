import 'package:flutter/material.dart';

import '../services/app_auth_service.dart';
import '../services/notes_service.dart';
import 'notes_folder_page.dart';

class NotesFoldersPage extends StatelessWidget {
  const NotesFoldersPage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;

    return Scaffold(
      appBar: AppBar(title: const Text('Notes folders')),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : AnimatedBuilder(
              animation: NotesService.instance,
              builder: (context, _) {
                final folders = NotesService.instance.getFolders(email);

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: folders.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 10),
                  itemBuilder: (context, index) {
                    final folder = folders[index];
                    final noteCount = NotesService.instance
                        .getNotes(email, folder.id)
                        .length;

                    return ListTile(
                      tileColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      leading: CircleAvatar(
                        backgroundColor: folder.color.withValues(alpha: 0.16),
                        child: Icon(Icons.folder, color: folder.color),
                      ),
                      title: Text(folder.name),
                      subtitle: Text('$noteCount notes'),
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
                    );
                  },
                );
              },
            ),
    );
  }
}
