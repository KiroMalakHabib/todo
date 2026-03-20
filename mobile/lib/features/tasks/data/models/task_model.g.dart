// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint

part of 'task_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

TaskModel _$TaskModelFromJson(Map<String, dynamic> json) => TaskModel(
      id: json['id'] as String,
      title: json['title'] as String,
      description: json['description'] as String?,
      status: json['status'] as String,
      priority: (json['priority'] as num).toInt(),
      dueDate: json['dueDate'] as String?,
      doneAt: json['doneAt'] as String?,
      archivedAt: json['archivedAt'] as String?,
      createdAt: json['createdAt'] as String,
      updatedAt: json['updatedAt'] as String,
      attachments: (json['attachments'] as List<dynamic>?)
              ?.map((e) =>
                  AttachmentModel.fromJson(e as Map<String, dynamic>))
              .toList() ??
          const [],
    );

Map<String, dynamic> _$TaskModelToJson(TaskModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'title': instance.title,
      'description': instance.description,
      'status': instance.status,
      'priority': instance.priority,
      'dueDate': instance.dueDate,
      'doneAt': instance.doneAt,
      'archivedAt': instance.archivedAt,
      'createdAt': instance.createdAt,
      'updatedAt': instance.updatedAt,
      'attachments': instance.attachments,
    };

AttachmentModel _$AttachmentModelFromJson(Map<String, dynamic> json) =>
    AttachmentModel(
      id: json['id'] as String,
      filename: json['filename'] as String,
      mimetype: json['mimetype'] as String,
      sizeBytes: _parseInt(json['sizeBytes']),
      createdAt: json['createdAt'] as String,
    );

Map<String, dynamic> _$AttachmentModelToJson(AttachmentModel instance) =>
    <String, dynamic>{
      'id': instance.id,
      'filename': instance.filename,
      'mimetype': instance.mimetype,
      'sizeBytes': instance.sizeBytes,
      'createdAt': instance.createdAt,
    };
