import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../providers/tasks_provider.dart';
import '../../domain/entities/task_entity.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../widgets/attachment_viewers.dart';

// Allowed extensions for the file picker
const _kAllowedExtensions = [
  // images
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic',
  // pdf
  'pdf',
  // audio
  'mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac',
];

class TaskDetailScreen extends ConsumerStatefulWidget {
  final String taskId;
  const TaskDetailScreen({super.key, required this.taskId});

  @override
  ConsumerState<TaskDetailScreen> createState() => _TaskDetailScreenState();
}

class _TaskDetailScreenState extends ConsumerState<TaskDetailScreen> {
  bool _uploadingAttachment = false;

  Future<void> _addAttachment(TaskEntity task) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _kAllowedExtensions,
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;

    final file = result.files.first;
    if (file.bytes == null) return;

    setState(() => _uploadingAttachment = true);
    try {
      final dio = ref.read(dioProvider);
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(file.bytes!, filename: file.name),
      });
      await dio.post(ApiEndpoints.attachments(task.id), data: formData);
      await ref.read(tasksNotifierProvider.notifier).loadTasks();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Upload failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingAttachment = false);
    }
  }

  Future<void> _openAttachment(AttachmentEntity attachment) async {
    final dio = ref.read(dioProvider);
    final res =
        await dio.get(ApiEndpoints.attachment(widget.taskId, attachment.id));
    final url = res.data['url'] as String;
    if (!mounted) return;
    final err = await openAttachment(
      context,
      dio: dio,
      signedUrl: url,
      mimetype: attachment.mimetype,
      filename: attachment.filename,
    );
    if (err != null && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(err)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final tasksState = ref.watch(tasksNotifierProvider);
    final notifier = ref.read(tasksNotifierProvider.notifier);

    final tasksAsync = tasksState.tasks;

    if (tasksAsync.isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (tasksAsync.hasError) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Detail')),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 48),
              const SizedBox(height: 12),
              const Text('Failed to load task.'),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () =>
                    ref.read(tasksNotifierProvider.notifier).loadTasks(),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    final task = tasksAsync.valueOrNull?.where((t) => t.id == widget.taskId).firstOrNull;

    if (task == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Task Detail')),
        body: const Center(child: Text('Task not found.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Task Detail'),
        actions: [
          if (task.status != TaskStatus.archived)
            IconButton(
              icon: const Icon(Icons.delete_outline),
              color: AppColors.error,
              onPressed: () async {
                final confirmed = await _confirmDelete(context);
                if (confirmed == true) {
                  await notifier.deleteTask(task.id);
                  if (context.mounted) context.pop();
                }
              },
            ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Status & Priority row ──────────────────────────────────
          Row(children: [
            _StatusChip(status: task.status),
            const SizedBox(width: 8),
            if (task.status != TaskStatus.archived)
              GestureDetector(
                onTap: () => _editPriority(context, task, notifier),
                child: _PriorityChip(priority: task.priority),
              )
            else
              _PriorityChip(priority: task.priority),
          ]),
          const SizedBox(height: 16),

          // ── Title ──────────────────────────────────────────────────
          Text(task.title, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 8),

          // ── Description ────────────────────────────────────────────
          if (task.description != null) ...[
            Text(task.description!,
                style: Theme.of(context).textTheme.bodyMedium),
            const SizedBox(height: 16),
          ],

          // ── Dates ──────────────────────────────────────────────────
          if (task.dueDate != null)
            _InfoRow(
              icon: Icons.event_outlined,
              label: 'Due',
              value: task.dueDate!.toLocal().toString().split(' ').first,
            ),
          _InfoRow(
            icon: Icons.schedule,
            label: 'Created',
            value: task.createdAt.toLocal().toString().split(' ').first,
          ),

          const Divider(height: 32),

          // ── Attachments ────────────────────────────────────────────
          Text('Attachments (${task.attachments.length}/3)',
              style: Theme.of(context).textTheme.titleSmall),
          const SizedBox(height: 8),
          ...task.attachments.map((a) => _AttachmentTile(
                attachment: a,
                onOpen: () => _openAttachment(a),
              )),
          if (task.attachments.length < 3 &&
              task.status != TaskStatus.archived)
            _uploadingAttachment
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 8),
                    child: LinearProgressIndicator(),
                  )
                : OutlinedButton.icon(
                    onPressed: () => _addAttachment(task),
                    icon: const Icon(Icons.attach_file),
                    label: const Text('Add Attachment'),
                  ),

          const Divider(height: 32),

          // ── Transition buttons ─────────────────────────────────────
          _TransitionButtons(task: task, notifier: notifier),
        ],
      ),
    );
  }

  Future<void> _editPriority(
      BuildContext context, TaskEntity task, TasksNotifier notifier) async {
    int draft = task.priority;
    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setLocal) => AlertDialog(
          title: const Text('Change Priority'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Priority: $draft',
                  style: Theme.of(ctx).textTheme.titleMedium),
              Slider(
                value: draft.toDouble(),
                min: 1,
                max: 10,
                divisions: 9,
                label: draft.toString(),
                onChanged: (v) => setLocal(() => draft = v.round()),
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => ctx.pop(), child: const Text('Cancel')),
            FilledButton(
              onPressed: () {
                ctx.pop();
                notifier.updatePriority(task.id, draft);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  Future<bool?> _confirmDelete(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Task?'),
        content: const Text('This action cannot be undone.'),
        actions: [
          TextButton(
              onPressed: () => ctx.pop(false), child: const Text('Cancel')),
          FilledButton(
            onPressed: () => ctx.pop(true),
            style: FilledButton.styleFrom(backgroundColor: AppColors.error),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }
}

// ── Attachment tile ────────────────────────────────────────────────────────────

class _AttachmentTile extends StatefulWidget {
  final AttachmentEntity attachment;
  final Future<void> Function() onOpen;
  const _AttachmentTile({required this.attachment, required this.onOpen});

  @override
  State<_AttachmentTile> createState() => _AttachmentTileState();
}

class _AttachmentTileState extends State<_AttachmentTile> {
  bool _loading = false;

  Future<void> _tap() async {
    setState(() => _loading = true);
    try {
      await widget.onOpen();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to open: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = attachmentKindFrom(widget.attachment.mimetype);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(attachmentIconFor(kind)),
      title: Text(widget.attachment.filename,
          maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Text(
          '${(widget.attachment.sizeBytes / 1024).toStringAsFixed(1)} KB'
          ' · ${widget.attachment.mimetype}'),
      trailing: _loading
          ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2))
          : const Icon(Icons.chevron_right),
      onTap: _loading ? null : _tap,
    );
  }
}

// ── Supporting widgets ────────────────────────────────────────────────────────

class _StatusChip extends StatelessWidget {
  final TaskStatus status;
  const _StatusChip({required this.status});

  String get label => switch (status) {
        TaskStatus.todo => 'To Do',
        TaskStatus.inProgress => 'In Progress',
        TaskStatus.done => 'Done',
        TaskStatus.archived => 'Archived',
      };

  Color get color => switch (status) {
        TaskStatus.todo => AppColors.todo,
        TaskStatus.inProgress => AppColors.inProgress,
        TaskStatus.done => AppColors.done,
        TaskStatus.archived => AppColors.archived,
      };

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text(label, style: TextStyle(color: color, fontSize: 12)),
      backgroundColor: color.withValues(alpha: 0.12),
      side: BorderSide(color: color.withValues(alpha: 0.4)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _PriorityChip extends StatelessWidget {
  final int priority;
  const _PriorityChip({required this.priority});

  @override
  Widget build(BuildContext context) {
    return Chip(
      label: Text('Priority $priority', style: const TextStyle(fontSize: 12)),
      visualDensity: VisualDensity.compact,
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(children: [
        Icon(icon, size: 16, color: Theme.of(context).colorScheme.outline),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w500)),
        Text(value),
      ]),
    );
  }
}

class _TransitionButtons extends StatelessWidget {
  final TaskEntity task;
  final TasksNotifier notifier;
  const _TransitionButtons({required this.task, required this.notifier});

  List<(TaskStatus, String, Color)> get _transitions => switch (task.status) {
        TaskStatus.todo => [
            (TaskStatus.inProgress, 'Start', AppColors.inProgress)
          ],
        TaskStatus.inProgress => [
            (TaskStatus.todo, 'Reset to Todo', AppColors.todo),
            (TaskStatus.done, 'Mark as Done', AppColors.done),
          ],
        TaskStatus.done => [
            (TaskStatus.inProgress, 'Reopen', AppColors.inProgress),
          ],
        TaskStatus.archived => [],
      };

  @override
  Widget build(BuildContext context) {
    if (_transitions.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _transitions.map((t) {
        final (status, label, color) = t;
        return Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: FilledButton(
            onPressed: () => notifier.updateStatus(task.id, status),
            style: FilledButton.styleFrom(backgroundColor: color),
            child: Text(label),
          ),
        );
      }).toList(),
    );
  }
}
