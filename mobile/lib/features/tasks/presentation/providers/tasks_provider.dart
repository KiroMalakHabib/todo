import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/task_repository_impl.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../../../../core/utils/sound_player.dart';

// ── State ────────────────────────────────────────────────────────────────────

class TasksState {
  final AsyncValue<List<TaskEntity>> tasks;
  final TaskStatus? activeFilter;

  const TasksState({
    this.tasks = const AsyncValue.loading(),
    this.activeFilter,
  });

  TasksState copyWith({
    AsyncValue<List<TaskEntity>>? tasks,
    TaskStatus? activeFilter,
    bool clearFilter = false,
  }) {
    return TasksState(
      tasks: tasks ?? this.tasks,
      activeFilter: clearFilter ? null : (activeFilter ?? this.activeFilter),
    );
  }
}

// ── Notifier ─────────────────────────────────────────────────────────────────

class TasksNotifier extends StateNotifier<TasksState> {
  final TaskRepository _repository;
  final SoundPlayerBase _soundPlayer;

  TasksNotifier(this._repository, this._soundPlayer)
      : super(const TasksState()) {
    loadTasks();
  }

  Future<void> loadTasks({TaskStatus? status}) async {
    state = state.copyWith(tasks: const AsyncValue.loading());
    final result = await _repository.getTasks(status: status ?? state.activeFilter);
    result.fold(
      (failure) => state = state.copyWith(
        tasks: AsyncValue.error(failure.message, StackTrace.current),
      ),
      (tasks) => state = state.copyWith(tasks: AsyncValue.data(tasks)),
    );
  }

  void setFilter(TaskStatus? status) {
    state = state.copyWith(activeFilter: status, clearFilter: status == null);
    loadTasks(status: status);
  }

  Future<bool> createTask({
    required String title,
    String? description,
    int? priority,
    DateTime? dueDate,
  }) async {
    return (await createTaskAndReturnId(
          title: title,
          description: description,
          priority: priority,
          dueDate: dueDate,
        )) !=
        null;
  }

  Future<String?> createTaskAndReturnId({
    required String title,
    String? description,
    int? priority,
    DateTime? dueDate,
  }) async {
    final result = await _repository.createTask(
      title: title,
      description: description,
      priority: priority,
      dueDate: dueDate,
    );
    return result.fold((_) => null, (task) {
      final current = state.tasks.valueOrNull ?? [];
      state = state.copyWith(tasks: AsyncValue.data([task, ...current]));
      return task.id;
    });
  }

  Future<bool> updateStatus(String taskId, TaskStatus newStatus) async {
    final result = await _repository.updateTaskStatus(taskId, newStatus);
    return result.fold((_) => false, (updated) {
      _playStatusSound(newStatus);
      final current = state.tasks.valueOrNull ?? [];
      final updated_ = current.map((t) => t.id == taskId ? updated : t).toList();
      state = state.copyWith(tasks: AsyncValue.data(updated_));
      return true;
    });
  }

  Future<bool> updatePriority(String taskId, int priority) async {
    final result = await _repository.updateTask(taskId, priority: priority);
    return result.fold((_) => false, (updated) {
      final current = state.tasks.valueOrNull ?? [];
      state = state.copyWith(
        tasks: AsyncValue.data(
          current.map((t) => t.id == taskId ? updated : t).toList(),
        ),
      );
      return true;
    });
  }

  void clearAll() {
    state = state.copyWith(tasks: const AsyncValue.data([]));
  }

  Future<bool> deleteTask(String taskId) async {
    final result = await _repository.deleteTask(taskId);
    return result.fold((_) => false, (_) {
      final current = state.tasks.valueOrNull ?? [];
      state = state.copyWith(
        tasks: AsyncValue.data(current.where((t) => t.id != taskId).toList()),
      );
      return true;
    });
  }

  void _playStatusSound(TaskStatus status) {
    switch (status) {
      case TaskStatus.inProgress:
        _soundPlayer.playTaskInProgress();
        break;
      case TaskStatus.done:
        _soundPlayer.playTaskDone();
        break;
      case TaskStatus.archived:
        _soundPlayer.playTaskArchived();
        break;
      default:
        break;
    }
  }
}

// ── Providers ─────────────────────────────────────────────────────────────────

final tasksNotifierProvider =
    StateNotifierProvider<TasksNotifier, TasksState>((ref) {
  return TasksNotifier(
    ref.watch(taskRepositoryProvider),
    ref.watch(soundPlayerProvider),
  );
});
