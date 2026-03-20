import 'package:dartz/dartz.dart';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/errors/failures.dart';
import '../../domain/entities/task_entity.dart';
import '../../domain/repositories/task_repository.dart';
import '../datasources/task_remote_datasource.dart';

class TaskRepositoryImpl implements TaskRepository {
  final TaskRemoteDataSource _dataSource;
  TaskRepositoryImpl(this._dataSource);

  @override
  Future<Either<Failure, List<TaskEntity>>> getTasks({TaskStatus? status}) async {
    return _safeCall(() async {
      final models = await _dataSource.getTasks(status: status?.raw);
      return models.map((m) => m.toEntity()).toList();
    });
  }

  @override
  Future<Either<Failure, TaskEntity>> getTask(String id) async {
    return _safeCall(() async {
      final model = await _dataSource.getTask(id);
      return model.toEntity();
    });
  }

  @override
  Future<Either<Failure, TaskEntity>> createTask({
    required String title,
    String? description,
    int? priority,
    DateTime? dueDate,
  }) async {
    return _safeCall(() async {
      final model = await _dataSource.createTask({
        'title': title,
        if (description != null) 'description': description,
        if (priority != null) 'priority': priority,
        if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      });
      return model.toEntity();
    });
  }

  @override
  Future<Either<Failure, TaskEntity>> updateTask(
    String id, {
    String? title,
    String? description,
    int? priority,
    DateTime? dueDate,
  }) async {
    return _safeCall(() async {
      final model = await _dataSource.updateTask(id, {
        if (title != null) 'title': title,
        if (description != null) 'description': description,
        if (priority != null) 'priority': priority,
        if (dueDate != null) 'dueDate': dueDate.toIso8601String(),
      });
      return model.toEntity();
    });
  }

  @override
  Future<Either<Failure, TaskEntity>> updateTaskStatus(
    String id,
    TaskStatus status,
  ) async {
    return _safeCall(() async {
      final model = await _dataSource.updateTaskStatus(id, status.raw);
      return model.toEntity();
    });
  }

  @override
  Future<Either<Failure, void>> deleteTask(String id) async {
    return _safeCall(() async => _dataSource.deleteTask(id));
  }

  Future<Either<Failure, T>> _safeCall<T>(Future<T> Function() fn) async {
    try {
      return Right(await fn());
    } on DioException catch (e) {
      return Left(_mapDioError(e));
    } catch (e) {
      return Left(ServerFailure(e.toString()));
    }
  }

  Failure _mapDioError(DioException e) {
    switch (e.response?.statusCode) {
      case 401:
        return const UnauthorizedFailure();
      case 404:
        return const NotFoundFailure();
      case 422:
        return ValidationFailure(
          e.response?.data?['message']?.toString() ?? 'Validation error',
        );
      default:
        if (e.type == DioExceptionType.connectionTimeout ||
            e.type == DioExceptionType.receiveTimeout) {
          return const NetworkFailure('Request timed out');
        }
        return ServerFailure(
          e.message ?? 'Server error',
          statusCode: e.response?.statusCode,
        );
    }
  }
}

final taskRepositoryProvider = Provider<TaskRepository>((ref) {
  return TaskRepositoryImpl(ref.watch(taskRemoteDataSourceProvider));
});
