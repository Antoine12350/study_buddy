import 'package:flutter/material.dart';

import '../services/app_auth_service.dart';
import '../services/notes_service.dart';

class NotesFolderPage extends StatefulWidget {
  const NotesFolderPage({
    super.key,
    required this.folderId,
    required this.name,
  });

  final String folderId;
  final String name;

  @override
  State<NotesFolderPage> createState() => _NotesFolderPageState();
}

class _NotesFolderPageState extends State<NotesFolderPage> {
  Future<void> _showNoteDialog({StudyNote? existingNote}) async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: existingNote?.title);
    final bodyController = TextEditingController(text: existingNote?.body);
    final tagsController = TextEditingController(
      text: existingNote?.tags.join(', '),
    );
    Map<String, dynamic>? dialogResult;
    try {
      dialogResult = await showDialog<Map<String, dynamic>>(
        context: context,
        builder: (dialogContext) {
          return AlertDialog(
            title: Text(existingNote == null ? 'Add note' : 'Edit note'),
            content: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(labelText: 'Title'),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Enter a note title.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: bodyController,
                      maxLines: 5,
                      decoration: const InputDecoration(labelText: 'Body'),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Enter note content.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: tagsController,
                      decoration: const InputDecoration(
                        labelText: 'Tags, comma separated',
                      ),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () async {
                  final form = formKey.currentState;
                  if (form == null || !form.validate()) {
                    return;
                  }

                  final tags = tagsController.text
                      .split(',')
                      .map((tag) => tag.trim())
                      .where((tag) => tag.isNotEmpty)
                      .toList();

                  // Ensure keyboard is dismissed and pending input callbacks
                  // complete before we pop and later dispose controllers.
                  try {
                    FocusScope.of(dialogContext).unfocus();
                  } catch (_) {}

                  await Future.delayed(const Duration(milliseconds: 50));

                  if (!dialogContext.mounted) {
                    return;
                  }

                  Navigator.pop(dialogContext, {
                    'title': titleController.text,
                    'body': bodyController.text,
                    'tags': tags,
                    'isUpdate': existingNote != null,
                    'existingId': existingNote?.id,
                  });
                },
                child: Text(existingNote == null ? 'Save' : 'Update'),
              ),
            ],
          );
        },
      );
    } finally {
      // Delay disposal slightly to ensure any pending platform/input
      // callbacks complete. This prevents "TextEditingController used
      // after being disposed" errors when the input method sends late
      // events.
      Future.delayed(const Duration(milliseconds: 120), () {
        try {
          titleController.dispose();
        } catch (_) {}
        try {
          bodyController.dispose();
        } catch (_) {}
        try {
          tagsController.dispose();
        } catch (_) {}
      });
    }

    // Run add/update after the dialog is fully closed and controllers disposed
    // to avoid rebuilds during teardown causing framework assertions.
    if (dialogResult != null) {
      final tags =
          (dialogResult['tags'] as List<dynamic>?)
              ?.whereType<String>()
              .toList() ??
          <String>[];

      final isUpdate = dialogResult['isUpdate'] == true;
      final title = (dialogResult['title'] as String?) ?? '';
      final body = (dialogResult['body'] as String?) ?? '';
      final existingId = dialogResult['existingId'] as String?;

      if (!isUpdate) {
        await NotesService.instance.addNote(
          email: email,
          folderId: widget.folderId,
          title: title,
          body: body,
          tags: tags,
        );
      } else if (existingId != null) {
        await NotesService.instance.updateNote(
          email: email,
          noteId: existingId,
          folderId: widget.folderId,
          title: title,
          body: body,
          tags: tags,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.name),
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
      floatingActionButton: FloatingActionButton.extended(
        onPressed: email == null ? null : () => _showNoteDialog(),
        icon: const Icon(Icons.add),
        label: const Text('Add note'),
      ),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : AnimatedBuilder(
              animation: NotesService.instance,
              builder: (context, _) {
                final notes = NotesService.instance.getNotes(
                  email,
                  widget.folderId,
                );

                if (notes.isEmpty) {
                  return const Center(
                    child: Text('No notes yet. Add your first note.'),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(20),
                  itemCount: notes.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final note = notes[index];

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  note.title,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              PopupMenuButton<String>(
                                onSelected: (value) async {
                                  if (value == 'edit') {
                                    await _showNoteDialog(existingNote: note);
                                    return;
                                  }
                                  if (value == 'delete') {
                                    await NotesService.instance.deleteNote(
                                      email,
                                      note.id,
                                    );
                                  }
                                },
                                itemBuilder: (context) => const [
                                  PopupMenuItem<String>(
                                    value: 'edit',
                                    child: Text('Edit note'),
                                  ),
                                  PopupMenuItem<String>(
                                    value: 'delete',
                                    child: Text('Delete note'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Text(
                            note.body,
                            style: const TextStyle(color: Colors.black54),
                          ),
                          if (note.tags.isNotEmpty) ...[
                            const SizedBox(height: 12),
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
                  },
                );
              },
            ),
    );
  }
}
