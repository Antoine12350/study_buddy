import 'package:flutter/material.dart';

import '../app/theme/app_theme.dart';
import '../services/app_auth_service.dart';
import '../services/task_service.dart';

class CreateTaskPage extends StatefulWidget {
  const CreateTaskPage({super.key});

  @override
  State<CreateTaskPage> createState() => _CreateTaskPageState();
}

class _CreateTaskPageState extends State<CreateTaskPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _subjectController = TextEditingController();
  DateTime _selectedDate = DateTime.now().add(const Duration(days: 1));

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) {
      return;
    }

    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    await TaskService.instance.addTask(
      email: email,
      title: _titleController.text,
      subject: _subjectController.text,
      dueAt: _selectedDate,
    );

    if (!mounted) {
      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Mission')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Define your next academic milestone.',
                  style: AppTypography.displayMedium,
                ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  controller: _titleController,
                  decoration: const InputDecoration(labelText: 'Task title'),
                  validator: (value) => (value ?? '').trim().isEmpty
                      ? 'Enter a task title.'
                      : null,
                ),
                const SizedBox(height: AppSpacing.md),
                TextFormField(
                  controller: _subjectController,
                  decoration: const InputDecoration(labelText: 'Subject'),
                  validator: (value) =>
                      (value ?? '').trim().isEmpty ? 'Enter a subject.' : null,
                ),
                const SizedBox(height: AppSpacing.md),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Deadline'),
                  subtitle: Text(
                    '${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}',
                  ),
                  trailing: FilledButton.tonal(
                    onPressed: () async {
                      final now = DateTime.now();
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: _selectedDate,
                        firstDate: DateTime(now.year, now.month, now.day),
                        lastDate: DateTime(now.year + 3),
                      );
                      if (picked != null) {
                        setState(() {
                          _selectedDate = picked;
                        });
                      }
                    },
                    child: const Text('Pick'),
                  ),
                ),
                const SizedBox(height: AppSpacing.lg),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        vertical: AppSpacing.md,
                      ),
                    ),
                    onPressed: _submit,
                    child: const Text('Add Task'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TaskDetailPage extends StatefulWidget {
  const TaskDetailPage({super.key, required this.task});

  final StudyTask task;

  @override
  State<TaskDetailPage> createState() => _TaskDetailPageState();
}

class _TaskDetailPageState extends State<TaskDetailPage> {
  late final TextEditingController _titleController;
  late final TextEditingController _subjectController;
  late DateTime _dueAt;

  final List<_ChecklistItem> _checklist = <_ChecklistItem>[
    _ChecklistItem(label: 'Initial bibliography research', done: true),
    _ChecklistItem(label: 'Select 3 case studies', done: true),
    _ChecklistItem(label: 'Draft introduction chapter', done: false),
    _ChecklistItem(label: 'Review archival photography', done: false),
    _ChecklistItem(label: 'Compile comparison table', done: false),
  ];

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.task.title);
    _subjectController = TextEditingController(text: widget.task.subject);
    _dueAt = widget.task.dueAt;
  }

  @override
  void dispose() {
    _titleController.dispose();
    _subjectController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    await TaskService.instance.updateTask(
      email: email,
      taskId: widget.task.id,
      title: _titleController.text,
      subject: _subjectController.text,
      dueAt: _dueAt,
    );

    if (!mounted) {
      return;
    }

    Navigator.pop(context);
  }

  Future<void> _delete() async {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return;
    }

    await TaskService.instance.deleteTask(email, widget.task.id);
    if (!mounted) {
      return;
    }
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final doneCount = _checklist.where((item) => item.done).length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Detail'),
        actions: <Widget>[
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: <Widget>[
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Task title'),
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _subjectController,
              decoration: const InputDecoration(labelText: 'Subject'),
            ),
            const SizedBox(height: AppSpacing.md),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Deadline'),
              subtitle: Text(
                '${_dueAt.year}-${_dueAt.month.toString().padLeft(2, '0')}-${_dueAt.day.toString().padLeft(2, '0')}',
              ),
              trailing: FilledButton.tonal(
                onPressed: () async {
                  final now = DateTime.now();
                  final picked = await showDatePicker(
                    context: context,
                    initialDate: _dueAt,
                    firstDate: DateTime(now.year, now.month, now.day),
                    lastDate: DateTime(now.year + 3),
                  );
                  if (picked != null) {
                    setState(() {
                      _dueAt = picked;
                    });
                  }
                },
                child: const Text('Edit'),
              ),
            ),
            const SizedBox(height: AppSpacing.lg),
            Row(
              children: <Widget>[
                const Text('Checklist', style: AppTypography.headlineSmall),
                const Spacer(),
                Text(
                  '$doneCount of ${_checklist.length} complete',
                  style: AppTypography.labelSmall,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            ..._checklist.asMap().entries.map((entry) {
              final i = entry.key;
              final item = entry.value;
              return CheckboxListTile(
                value: item.done,
                title: Text(item.label),
                onChanged: (value) {
                  setState(() {
                    _checklist[i] = item.copyWith(done: value ?? false);
                  });
                },
              );
            }),
            const SizedBox(height: AppSpacing.lg),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
                onPressed: _save,
                child: const Text('Save Changes'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class PlannerArchivePage extends StatelessWidget {
  const PlannerArchivePage({super.key});

  @override
  Widget build(BuildContext context) {
    final email = AppAuthService.instance.currentUserEmail;
    if (email == null) {
      return const Scaffold(body: Center(child: Text('Please sign in again.')));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Archive of Accomplishments')),
      body: AnimatedBuilder(
        animation: TaskService.instance,
        builder: (context, _) {
          final completed = TaskService.instance
              .getTasks(email)
              .where((task) => task.completed)
              .toList();

          if (completed.isEmpty) {
            return const Center(
              child: Text(
                'No completed tasks yet. Finish a mission to archive it.',
              ),
            );
          }

          return ListView.separated(
            padding: const EdgeInsets.all(AppSpacing.lg),
            itemCount: completed.length,
            separatorBuilder: (context, index) =>
                const SizedBox(height: AppSpacing.sm),
            itemBuilder: (context, index) {
              final task = completed[index];
              return Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(task.title, style: AppTypography.titleLarge),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      task.subject,
                      style: AppTypography.bodySmall.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      'Completed mission • Due ${task.dueAt.year}-${task.dueAt.month.toString().padLeft(2, '0')}-${task.dueAt.day.toString().padLeft(2, '0')}',
                      style: AppTypography.labelSmall.copyWith(
                        color: AppColors.textSecondary,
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

class _ChecklistItem {
  const _ChecklistItem({required this.label, required this.done});

  final String label;
  final bool done;

  _ChecklistItem copyWith({String? label, bool? done}) {
    return _ChecklistItem(label: label ?? this.label, done: done ?? this.done);
  }
}
