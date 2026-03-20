import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:smart_task_manager/core/errors/failures.dart';
import 'package:smart_task_manager/core/utils/sound_player.dart';
import 'package:smart_task_manager/features/tasks/data/repositories/task_repository_impl.dart';
import 'package:smart_task_manager/features/tasks/domain/entities/task_entity.dart';
import 'package:smart_task_manager/features/tasks/domain/repositories/task_repository.dart';
import 'package:smart_task_manager/features/tasks/presentation/providers/tasks_provider.dart';

// ── Mocks & fakes ─────────────────────────────────────────────────────────────

class MockTaskRepository extends Mock implements TaskRepository {}

/// No-op sound player — avoids platform channel calls in unit tests.
class FakeSoundPlayer implements SoundPlayerBase {
  @override
  Future<void> playTaskInProgress() async {}
  @override
  Future<void> playTaskDone() async {}
  @override
  Future<void> playTaskArchived() async {}
}

// ── Helpers ───────────────────────────────────────────────────────────────────

TaskEntity makeTask({
  String id = 'task-1',
  String title = 'Test',
  TaskStatus status = TaskStatus.todo,
  int priority = 1,
}) {
  final now = DateTime.now();
  return TaskEntity(
    id: id,
    title: title,
    status: status,
    priority: priority,
    createdAt: now,
    updatedAt: now,
  );
}

ProviderContainer makeContainer(TaskRepository repo) {
  return ProviderContainer(
    overrides: [
      taskRepositoryProvider.overrideWithValue(repo),
      // Inject no-op so tests never touch platform channels
      soundPlayerProvider.overrideWithValue(FakeSoundPlayer()),
    ],
  );
}

// ── Tests ─────────────────────────────────────────────────────────────────────

void main() {
  late MockTaskRepository mockRepo;

  setUp(() {
    mockRepo = MockTaskRepository();
    registerFallbackValue(TaskStatus.todo);
  });

  group('TasksNotifier', () {
    test('initial state loads tasks from repository', () async {
      final tasks = [makeTask(), makeTask(id: 'task-2', title: 'Task 2')];
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(tasks));

      final container = makeContainer(mockRepo);
      container.read(tasksNotifierProvider); // trigger provider creation
      await Future.delayed(Duration.zero);

      final state = container.read(tasksNotifierProvider);
      expect(state.tasks.valueOrNull, hasLength(2));
    });

    test('loading state is emitted before data', () async {
      // Keep future pending to observe loading state
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) => Completer<Either<Failure, List<TaskEntity>>>().future);

      final container = makeContainer(mockRepo);
      // Reading triggers provider creation — future hasn't resolved yet
      final state = container.read(tasksNotifierProvider);
      expect(state.tasks, isA<AsyncLoading>());
    });

    test('error state is emitted on failure', () async {
      // Use a Completer so we control exactly when the future resolves
      final completer = Completer<Either<Failure, List<TaskEntity>>>();
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) => completer.future);

      final container = makeContainer(mockRepo);
      expect(container.read(tasksNotifierProvider).tasks, isA<AsyncLoading>());

      // Resolve with failure, then drain the event loop
      completer.complete(Left(const NetworkFailure()));
      await Future.delayed(Duration.zero);

      expect(container.read(tasksNotifierProvider).tasks, isA<AsyncError>());
    });

    test('createTask prepends new task to list', () async {
      final tasks = [makeTask()];
      final newTask = makeTask(id: 'new-task', title: 'New');

      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right(tasks));
      when(() => mockRepo.createTask(
            title: any(named: 'title'),
            description: any(named: 'description'),
            priority: any(named: 'priority'),
            dueDate: any(named: 'dueDate'),
          )).thenAnswer((_) async => Right(newTask));

      final container = makeContainer(mockRepo);
      await Future.delayed(Duration.zero);

      final notifier = container.read(tasksNotifierProvider.notifier);
      final result = await notifier.createTask(title: 'New');

      expect(result, isTrue);
      final state = container.read(tasksNotifierProvider);
      expect(state.tasks.valueOrNull, hasLength(2));
      expect(state.tasks.valueOrNull!.first.id, 'new-task');
    });

    test('updateStatus updates matching task in list', () async {
      final task = makeTask(status: TaskStatus.todo);
      final updated = makeTask(status: TaskStatus.inProgress);

      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right([task]));
      when(() => mockRepo.updateTaskStatus(any(), any()))
          .thenAnswer((_) async => Right(updated));

      final container = makeContainer(mockRepo);
      await Future.delayed(Duration.zero);

      final notifier = container.read(tasksNotifierProvider.notifier);
      await notifier.updateStatus('task-1', TaskStatus.inProgress);

      final state = container.read(tasksNotifierProvider);
      expect(state.tasks.valueOrNull!.first.status, TaskStatus.inProgress);
    });

    test('deleteTask removes task from list', () async {
      final task = makeTask();

      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right([task]));
      when(() => mockRepo.deleteTask(any()))
          .thenAnswer((_) async => const Right(null));

      final container = makeContainer(mockRepo);
      await Future.delayed(Duration.zero);

      final notifier = container.read(tasksNotifierProvider.notifier);
      await notifier.deleteTask('task-1');

      final state = container.read(tasksNotifierProvider);
      expect(state.tasks.valueOrNull, isEmpty);
    });

    test('setFilter reloads tasks with given status', () async {
      when(() => mockRepo.getTasks(status: any(named: 'status')))
          .thenAnswer((_) async => Right([]));

      final container = makeContainer(mockRepo);
      await Future.delayed(Duration.zero);

      final notifier = container.read(tasksNotifierProvider.notifier);
      notifier.setFilter(TaskStatus.inProgress);
      await Future.delayed(Duration.zero);

      verify(() => mockRepo.getTasks(status: TaskStatus.inProgress)).called(1);
    });
  });
}
