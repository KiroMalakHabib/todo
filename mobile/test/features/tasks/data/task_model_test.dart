import 'package:flutter_test/flutter_test.dart';
import 'package:smart_task_manager/features/tasks/data/models/task_model.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task_entity.dart';

void main() {
  group('TaskModel', () {
    final taskJson = {
      'id': 'uuid-123',
      'title': 'Test Task',
      'description': 'A description',
      'status': 'IN_PROGRESS',
      'priority': 7,
      'dueDate': '2026-04-01T00:00:00.000Z',
      'doneAt': null,
      'archivedAt': null,
      'createdAt': '2026-03-20T10:00:00.000Z',
      'updatedAt': '2026-03-20T11:00:00.000Z',
      'attachments': [
        {
          'id': 'att-1',
          'filename': 'spec.pdf',
          'mimetype': 'application/pdf',
          'sizeBytes': 2048,
          'createdAt': '2026-03-20T10:05:00.000Z',
        },
      ],
    };

    test('fromJson parses all fields correctly', () {
      final model = TaskModel.fromJson(taskJson);

      expect(model.id, 'uuid-123');
      expect(model.title, 'Test Task');
      expect(model.status, 'IN_PROGRESS');
      expect(model.priority, 7);
      expect(model.attachments, hasLength(1));
      expect(model.attachments.first.filename, 'spec.pdf');
    });

    test('toEntity maps status string to enum', () {
      final entity = TaskModel.fromJson(taskJson).toEntity();

      expect(entity.status, TaskStatus.inProgress);
      expect(entity.priority, 7);
      expect(entity.dueDate, isNotNull);
      expect(entity.attachments, hasLength(1));
    });

    test('toEntity maps DONE status and doneAt', () {
      final json = Map<String, dynamic>.from(taskJson)
        ..['status'] = 'DONE'
        ..['doneAt'] = '2026-03-19T12:00:00.000Z';

      final entity = TaskModel.fromJson(json).toEntity();

      expect(entity.status, TaskStatus.done);
      expect(entity.doneAt, isNotNull);
    });

    test('toEntity handles null optional fields', () {
      final minimal = {
        'id': 'uuid-min',
        'title': 'Minimal',
        'status': 'TODO',
        'priority': 1,
        'createdAt': '2026-03-20T00:00:00.000Z',
        'updatedAt': '2026-03-20T00:00:00.000Z',
        'attachments': <dynamic>[],
      };

      final entity = TaskModel.fromJson(minimal).toEntity();

      expect(entity.description, isNull);
      expect(entity.dueDate, isNull);
      expect(entity.doneAt, isNull);
      expect(entity.attachments, isEmpty);
    });
  });
}
