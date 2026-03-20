import 'package:json_annotation/json_annotation.dart';
import '../../domain/entities/task_entity.dart';

part 'task_model.g.dart';

@JsonSerializable()
class TaskModel {
  final String id;
  final String title;
  final String? description;
  final String status;
  final int priority;
  @JsonKey(name: 'dueDate')
  final String? dueDate;
  @JsonKey(name: 'doneAt')
  final String? doneAt;
  @JsonKey(name: 'archivedAt')
  final String? archivedAt;
  @JsonKey(name: 'createdAt')
  final String createdAt;
  @JsonKey(name: 'updatedAt')
  final String updatedAt;
  final List<AttachmentModel> attachments;

  const TaskModel({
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

  factory TaskModel.fromJson(Map<String, dynamic> json) =>
      _$TaskModelFromJson(json);

  Map<String, dynamic> toJson() => _$TaskModelToJson(this);

  TaskEntity toEntity() => TaskEntity(
        id: id,
        title: title,
        description: description,
        status: TaskStatusX.fromRaw(status),
        priority: priority,
        dueDate: dueDate != null ? DateTime.parse(dueDate!) : null,
        doneAt: doneAt != null ? DateTime.parse(doneAt!) : null,
        archivedAt: archivedAt != null ? DateTime.parse(archivedAt!) : null,
        createdAt: DateTime.parse(createdAt),
        updatedAt: DateTime.parse(updatedAt),
        attachments: attachments.map((a) => a.toEntity()).toList(),
      );
}

// node-postgres returns bigint columns as strings; handle both.
int _parseInt(dynamic v) => int.parse(v.toString());

@JsonSerializable()
class AttachmentModel {
  final String id;
  final String filename;
  final String mimetype;
  @JsonKey(name: 'sizeBytes', fromJson: _parseInt)
  final int sizeBytes;
  @JsonKey(name: 'createdAt')
  final String createdAt;

  const AttachmentModel({
    required this.id,
    required this.filename,
    required this.mimetype,
    required this.sizeBytes,
    required this.createdAt,
  });

  factory AttachmentModel.fromJson(Map<String, dynamic> json) =>
      _$AttachmentModelFromJson(json);

  Map<String, dynamic> toJson() => _$AttachmentModelToJson(this);

  AttachmentEntity toEntity() => AttachmentEntity(
        id: id,
        filename: filename,
        mimetype: mimetype,
        sizeBytes: sizeBytes,
        createdAt: DateTime.parse(createdAt),
      );
}
