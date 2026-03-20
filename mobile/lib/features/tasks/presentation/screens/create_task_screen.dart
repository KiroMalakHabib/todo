import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:file_picker/file_picker.dart';
import 'package:dio/dio.dart';
import '../providers/tasks_provider.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';

const _kAllowedExtensions = [
  'jpg', 'jpeg', 'png', 'gif', 'webp', 'heic',
  'pdf',
  'mp3', 'wav', 'm4a', 'aac', 'ogg', 'flac',
];

class CreateTaskScreen extends ConsumerStatefulWidget {
  const CreateTaskScreen({super.key});

  @override
  ConsumerState<CreateTaskScreen> createState() => _CreateTaskScreenState();
}

class _CreateTaskScreenState extends ConsumerState<CreateTaskScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  int _priority = 1;
  DateTime? _dueDate;
  bool _loading = false;
  final List<PlatformFile> _pendingAttachments = [];

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _pickAttachment() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: _kAllowedExtensions,
      withData: true,
    );
    if (result != null && result.files.isNotEmpty) {
      setState(() => _pendingAttachments.add(result.files.first));
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);

    final notifier = ref.read(tasksNotifierProvider.notifier);
    final taskId = await notifier.createTaskAndReturnId(
      title: _titleController.text.trim(),
      description: _descController.text.trim().isEmpty
          ? null
          : _descController.text.trim(),
      priority: _priority,
      dueDate: _dueDate,
    );

    if (taskId != null && _pendingAttachments.isNotEmpty) {
      final dio = ref.read(dioProvider);
      for (final attachment in _pendingAttachments) {
        try {
          final formData = FormData.fromMap({
            'file': MultipartFile.fromBytes(
              attachment.bytes!,
              filename: attachment.name,
            ),
          });
          await dio.post(ApiEndpoints.attachments(taskId), data: formData);
        } catch (_) {
          // Attachment upload failed — task was still created
        }
      }
      await notifier.loadTasks();
    }

    setState(() => _loading = false);

    if (!mounted) return;
    if (taskId != null) {
      context.pop();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to create task. Try again.')),
      );
    }
  }

  Future<void> _pickDueDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _dueDate = picked);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('New Task')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // ── Title ──────────────────────────────────────────────────
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'Title *',
                hintText: 'What needs to be done?',
                border: OutlineInputBorder(),
              ),
              textCapitalization: TextCapitalization.sentences,
              maxLength: 500,
              validator: (v) =>
                  v == null || v.trim().isEmpty ? 'Title is required' : null,
            ),
            const SizedBox(height: 16),

            // ── Description ────────────────────────────────────────────
            TextFormField(
              controller: _descController,
              decoration: const InputDecoration(
                labelText: 'Description',
                hintText: 'Optional details...',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 4,
              textCapitalization: TextCapitalization.sentences,
            ),
            const SizedBox(height: 16),

            // ── Priority ───────────────────────────────────────────────
            Row(
              children: [
                const Text('Priority:'),
                const SizedBox(width: 12),
                Expanded(
                  child: Slider(
                    value: _priority.toDouble(),
                    min: 1,
                    max: 10,
                    divisions: 9,
                    label: _priority.toString(),
                    onChanged: (v) => setState(() => _priority = v.round()),
                  ),
                ),
                SizedBox(
                  width: 32,
                  child: Text('$_priority', textAlign: TextAlign.center),
                ),
              ],
            ),
            const SizedBox(height: 8),

            // ── Due date ───────────────────────────────────────────────
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.calendar_today_outlined),
              title: Text(
                _dueDate == null
                    ? 'Set due date'
                    : 'Due: ${_dueDate!.toLocal().toString().split(' ').first}',
              ),
              onTap: _pickDueDate,
              trailing: _dueDate != null
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () => setState(() => _dueDate = null),
                    )
                  : null,
            ),

            // ── Attachments ────────────────────────────────────────────
            ..._pendingAttachments.asMap().entries.map((entry) => ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.attach_file),
                  title: Text(
                    entry.value.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.clear),
                    onPressed: () => setState(
                        () => _pendingAttachments.removeAt(entry.key)),
                  ),
                )),
            if (_pendingAttachments.length < 3)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.attach_file),
                title: Text(
                  _pendingAttachments.isEmpty
                      ? 'Add attachment (optional)'
                      : 'Add another attachment',
                ),
                onTap: _pickAttachment,
              ),
            const SizedBox(height: 24),

            // ── Submit ─────────────────────────────────────────────────
            FilledButton(
              onPressed: _loading ? null : _submit,
              child: _loading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Create Task'),
            ),
          ],
        ),
      ),
    );
  }
}
