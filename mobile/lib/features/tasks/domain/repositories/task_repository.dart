import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/task_entity.dart';

abstract class TaskRepository {
  Future<Either<Failure, List<TaskEntity>>> getTasks({TaskStatus? status});
  Future<Either<Failure, TaskEntity>> getTask(String id);
  Future<Either<Failure, TaskEntity>> createTask({
    required String title,
    String? description,
    int? priority,
    DateTime? dueDate,
  });
  Future<Either<Failure, TaskEntity>> updateTask(
    String id, {
    String? title,
    String? description,
    int? priority,
    DateTime? dueDate,
  });
  Future<Either<Failure, TaskEntity>> updateTaskStatus(
    String id,
    TaskStatus status,
  );
  Future<Either<Failure, void>> deleteTask(String id);
}
