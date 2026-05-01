import 'package:flutter/material.dart';

import '../services/app_auth_service.dart';
import '../services/notes_service.dart';

class SearchPage extends StatefulWidget {
  const SearchPage({super.key});

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;

    return Scaffold(
      appBar: AppBar(title: const Text('Search')),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : AnimatedBuilder(
              animation: NotesService.instance,
              builder: (context, _) {
                final query = _searchController.text;
                final results = NotesService.instance.searchNotes(email, query);
                final folders = NotesService.instance.getFolders(email);

                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: const InputDecoration(
                        labelText: 'Search notes by title, body, or tag',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (query.trim().isEmpty)
                      const Text(
                        'Start typing to search your notes.',
                        style: TextStyle(color: Colors.black54),
                      )
                    else if (results.isEmpty)
                      const Text(
                        'No notes matched your search.',
                        style: TextStyle(color: Colors.black54),
                      )
                    else
                      ...results.map((note) {
                        final folder = folders.firstWhere(
                          (folder) => folder.id == note.folderId,
                          orElse: () => const NoteFolder(
                            id: '',
                            name: 'Unknown folder',
                            colorValue: 0xFF0A9D46,
                          ),
                        );

                        return Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.title,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                folder.name,
                                style: const TextStyle(color: Colors.black54),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                note.body,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.black87),
                              ),
                              if (note.tags.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: note.tags
                                      .map((tag) => Chip(label: Text(tag)))
                                      .toList(),
                                ),
                              ],
                            ],
                          ),
                        );
                      }),
                  ],
                );
              },
            ),
    );
  }
}
