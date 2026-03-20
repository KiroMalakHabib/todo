import 'package:flutter_test/flutter_test.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task_entity.dart';

void main() {
  group('TaskStatus', () {
    test('fromRaw correctly maps all status strings', () {
      expect(TaskStatusX.fromRaw('TODO'), TaskStatus.todo);
      expect(TaskStatusX.fromRaw('IN_PROGRESS'), TaskStatus.inProgress);
      expect(TaskStatusX.fromRaw('DONE'), TaskStatus.done);
      expect(TaskStatusX.fromRaw('ARCHIVED'), TaskStatus.archived);
    });

    test('fromRaw defaults to todo for unknown value', () {
      expect(TaskStatusX.fromRaw('UNKNOWN'), TaskStatus.todo);
    });

    test('raw returns correct API string', () {
      expect(TaskStatus.todo.raw, 'TODO');
      expect(TaskStatus.inProgress.raw, 'IN_PROGRESS');
      expect(TaskStatus.done.raw, 'DONE');
      expect(TaskStatus.archived.raw, 'ARCHIVED');
    });
  });

  group('TaskEntity', () {
    final now = DateTime.now();

    TaskEntity makeTask({
      String id = 'task-1',
      TaskStatus status = TaskStatus.todo,
      int priority = 1,
    }) =>
        TaskEntity(
          id: id,
          title: 'Test Task',
          status: status,
          priority: priority,
          createdAt: now,
          updatedAt: now,
        );

    test('equality is based on id, title, status, priority, updatedAt', () {
      final a = makeTask();
      final b = makeTask();
      expect(a, equals(b));
    });

    test('tasks with different ids are not equal', () {
      final a = makeTask(id: 'id-1');
      final b = makeTask(id: 'id-2');
      expect(a, isNot(equals(b)));
    });

    test('attachments default to empty list', () {
      expect(makeTask().attachments, isEmpty);
    });
  });
}
