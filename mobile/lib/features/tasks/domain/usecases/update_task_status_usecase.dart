import 'package:dartz/dartz.dart';
import '../../../../core/errors/failures.dart';
import '../entities/task_entity.dart';
import '../repositories/task_repository.dart';

class UpdateTaskStatusUseCase {
  final TaskRepository _repository;
  const UpdateTaskStatusUseCase(this._repository);

  Future<Either<Failure, TaskEntity>> call(String taskId, TaskStatus status) {
    return _repository.updateTaskStatus(taskId, status);
  }
}
