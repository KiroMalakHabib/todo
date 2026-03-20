import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/network/dio_client.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../models/task_model.dart';

abstract class TaskRemoteDataSource {
  Future<List<TaskModel>> getTasks({String? status});
  Future<TaskModel> getTask(String id);
  Future<TaskModel> createTask(Map<String, dynamic> data);
  Future<TaskModel> updateTask(String id, Map<String, dynamic> data);
  Future<TaskModel> updateTaskStatus(String id, String status);
  Future<void> deleteTask(String id);
}

class TaskRemoteDataSourceImpl implements TaskRemoteDataSource {
  final Dio _dio;
  TaskRemoteDataSourceImpl(this._dio);

  @override
  Future<List<TaskModel>> getTasks({String? status}) async {
    final response = await _dio.get(
      ApiEndpoints.tasks,
      queryParameters: {
        if (status != null) 'status': status,
      },
    );
    final items = (response.data['items'] as List)
        .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
        .toList();
    return items;
  }

  @override
  Future<TaskModel> getTask(String id) async {
    final response = await _dio.get(ApiEndpoints.task(id));
    return TaskModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<TaskModel> createTask(Map<String, dynamic> data) async {
    final response = await _dio.post(ApiEndpoints.tasks, data: data);
    return TaskModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<TaskModel> updateTask(String id, Map<String, dynamic> data) async {
    final response = await _dio.patch(ApiEndpoints.task(id), data: data);
    return TaskModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<TaskModel> updateTaskStatus(String id, String status) async {
    final response = await _dio.patch(
      ApiEndpoints.taskStatus(id),
      data: {'status': status},
    );
    return TaskModel.fromJson(response.data as Map<String, dynamic>);
  }

  @override
  Future<void> deleteTask(String id) async {
    await _dio.delete(ApiEndpoints.task(id));
  }
}

final taskRemoteDataSourceProvider = Provider<TaskRemoteDataSource>((ref) {
  return TaskRemoteDataSourceImpl(ref.watch(dioProvider));
});
