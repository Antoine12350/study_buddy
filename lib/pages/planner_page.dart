import 'package:flutter/material.dart';

import '../services/app_auth_service.dart';
import '../services/task_service.dart';

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  String? _email;

  @override
  void initState() {
    super.initState();
    _email = AppAuthService.instance.currentUserEmail;
    if (_email != null) {
      TaskService.instance.ensureTasksLoaded(_email!);
    }
  }

  Future<void> _showAddTaskDialog() async {
    await _showTaskDialog();
  }

  Future<void> _showEditTaskDialog(StudyTask task) async {
    await _showTaskDialog(existingTask: task);
  }

  Future<void> _showTaskDialog({StudyTask? existingTask}) async {
    final email = _email;
    if (email == null) {
      return;
    }

    final formKey = GlobalKey<FormState>();
    final titleController = TextEditingController(text: existingTask?.title);
    final subjectController = TextEditingController(
      text: existingTask?.subject,
    );
    DateTime selectedDate =
        existingTask?.dueAt ?? DateTime.now().add(const Duration(days: 1));

    await showDialog<void>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(existingTask == null ? 'Add task' : 'Edit task'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: titleController,
                      decoration: const InputDecoration(
                        labelText: 'Task title',
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Enter a task title.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: subjectController,
                      decoration: const InputDecoration(labelText: 'Subject'),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) {
                          return 'Enter a subject.';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Due: ${selectedDate.year}-${selectedDate.month.toString().padLeft(2, '0')}-${selectedDate.day.toString().padLeft(2, '0')}',
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            final now = DateTime.now();
                            final picked = await showDatePicker(
                              context: context,
                              initialDate: selectedDate,
                              firstDate: DateTime(now.year, now.month, now.day),
                              lastDate: DateTime(now.year + 3),
                            );
                            if (picked != null) {
                              setDialogState(() {
                                selectedDate = picked;
                              });
                            }
                          },
                          child: const Text('Pick date'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.pop(context);
                  },
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final form = formKey.currentState;
                    if (form == null || !form.validate()) {
                      return;
                    }

                    if (existingTask == null) {
                      await TaskService.instance.addTask(
                        email: email,
                        title: titleController.text,
                        subject: subjectController.text,
                        dueAt: selectedDate,
                      );
                    } else {
                      await TaskService.instance.updateTask(
                        email: email,
                        taskId: existingTask.id,
                        title: titleController.text,
                        subject: subjectController.text,
                        dueAt: selectedDate,
                      );
                    }

                    if (!context.mounted) {
                      return;
                    }
                    FocusManager.instance.primaryFocus?.unfocus();
                    Navigator.pop(context);
                  },
                  child: Text(existingTask == null ? 'Save' : 'Update'),
                ),
              ],
            );
          },
        );
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      titleController.dispose();
      subjectController.dispose();
    });
  }

  @override
  Widget build(BuildContext context) {
    final email = _email;
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      appBar: AppBar(title: const Text('Study Planner')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTaskDialog,
        icon: const Icon(Icons.add),
        label: const Text('Add task'),
      ),
      body: email == null
          ? const Center(child: Text('Please sign in again.'))
          : AnimatedBuilder(
              animation: TaskService.instance,
              builder: (context, _) {
                final tasks = TaskService.instance.getTasks(email);
                if (tasks.isEmpty) {
                  return const Center(
                    child: Text('No tasks yet. Add your first task.'),
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.all(isMobile ? 12 : 16),
                  itemCount: tasks.length,
                  separatorBuilder: (context, index) =>
                      SizedBox(height: isMobile ? 8 : 10),
                  itemBuilder: (context, index) {
                    final task = tasks[index];
                    return Container(
                      padding: EdgeInsets.all(isMobile ? 12 : 14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: isMobile
                          ? Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Checkbox(
                                      value: task.completed,
                                      onChanged: (_) {
                                        TaskService.instance.toggleTask(
                                          email,
                                          task.id,
                                        );
                                      },
                                    ),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            task.title,
                                            style: TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 14,
                                              decoration: task.completed
                                                  ? TextDecoration.lineThrough
                                                  : TextDecoration.none,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            task.subject,
                                            style: const TextStyle(
                                              color: Colors.black54,
                                              fontSize: 12,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    PopupMenuButton<String>(
                                      tooltip: 'Task actions',
                                      icon: const Icon(Icons.more_vert),
                                      onSelected: (value) async {
                                        if (value == 'edit') {
                                          await _showEditTaskDialog(task);
                                          return;
                                        }
                                        if (value == 'delete') {
                                          await TaskService.instance.deleteTask(
                                            email,
                                            task.id,
                                          );
                                        }
                                      },
                                      itemBuilder: (context) => const [
                                        PopupMenuItem<String>(
                                          value: 'edit',
                                          child: Text('Edit task'),
                                        ),
                                        PopupMenuItem<String>(
                                          value: 'delete',
                                          child: Text('Delete task'),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: Text(
                                    'due ${task.dueAt.year}-${task.dueAt.month.toString().padLeft(2, '0')}-${task.dueAt.day.toString().padLeft(2, '0')}',
                                    style: const TextStyle(
                                      color: Colors.black54,
                                      fontSize: 11,
                                    ),
                                  ),
                                ),
                              ],
                            )
                          : Row(
                              children: [
                                Checkbox(
                                  value: task.completed,
                                  onChanged: (_) {
                                    TaskService.instance.toggleTask(
                                      email,
                                      task.id,
                                    );
                                  },
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        task.title,
                                        style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          decoration: task.completed
                                              ? TextDecoration.lineThrough
                                              : TextDecoration.none,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${task.subject} • due ${task.dueAt.year}-${task.dueAt.month.toString().padLeft(2, '0')}-${task.dueAt.day.toString().padLeft(2, '0')}',
                                        style: const TextStyle(
                                          color: Colors.black54,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                PopupMenuButton<String>(
                                  tooltip: 'Task actions',
                                  icon: const Icon(Icons.more_vert),
                                  onSelected: (value) async {
                                    if (value == 'edit') {
                                      await _showEditTaskDialog(task);
                                      return;
                                    }
                                    if (value == 'delete') {
                                      await TaskService.instance.deleteTask(
                                        email,
                                        task.id,
                                      );
                                    }
                                  },
                                  itemBuilder: (context) => const [
                                    PopupMenuItem<String>(
                                      value: 'edit',
                                      child: Text('Edit task'),
                                    ),
                                    PopupMenuItem<String>(
                                      value: 'delete',
                                      child: Text('Delete task'),
                                    ),
                                  ],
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
