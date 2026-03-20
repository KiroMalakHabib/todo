import 'package:equatable/equatable.dart';

enum TaskStatus { todo, inProgress, done, archived }

extension TaskStatusX on TaskStatus {
  String get raw => switch (this) {
        TaskStatus.todo => 'TODO',
        TaskStatus.inProgress => 'IN_PROGRESS',
        TaskStatus.done => 'DONE',
        TaskStatus.archived => 'ARCHIVED',
      };

  static TaskStatus fromRaw(String raw) => switch (raw) {
        'IN_PROGRESS' => TaskStatus.inProgress,
        'DONE' => TaskStatus.done,
        'ARCHIVED' => TaskStatus.archived,
        _ => TaskStatus.todo,
      };
}

class TaskEntity extends Equatable {
  final String id;
  final String title;
  final String? description;
  final TaskStatus status;
  final int priority;
  final DateTime? dueDate;
  final DateTime? doneAt;
  final DateTime? archivedAt;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<AttachmentEntity> attachments;

  const TaskEntity({
    required this.id,
    required this.title,
    this.description,
    required this.status,
    required this.priority,
    this.dueDate,
    this.doneAt,
    this.archivedAt,
    required this.createdAt,
    required this.updatedAt,
    this.attachments = const [],
  });

  @override
  List<Object?> get props => [id, title, status, priority, updatedAt];
}

class AttachmentEntity extends Equatable {
  final String id;
  final String filename;
  final String mimetype;
  final int sizeBytes;
  final DateTime createdAt;

  const AttachmentEntity({
    required this.id,
    required this.filename,
    required this.mimetype,
    required this.sizeBytes,
    required this.createdAt,
  });

  @override
  List<Object> get props => [id];
}
