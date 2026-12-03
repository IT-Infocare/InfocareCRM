import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import '../models/task_model.dart';
import 'api_service.dart';

class TaskService {
  final ApiService _apiService;

  TaskService(this._apiService);

  Future<ApiResponse<List<TaskModel>>> getTasks({
    String? status,
    String? priority,
    String? branch,
  }) async {
    return _apiService.get<List<TaskModel>>(
      ApiEndpoints.tasks,
      queryParameters: {
        if (status != null) 'status': status,
        if (priority != null) 'priority': priority,
        if (branch != null) 'branch': branch,
      },
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<TaskModel>> updateTaskStatus(
    String id,
    String status,
  ) async {
    return _apiService.patch<TaskModel>(
      ApiEndpoints.taskStatus(id),
      data: {'status': status},
      fromJson: (json) => TaskModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<TaskModel>> createTask(
    Map<String, dynamic> payload,
  ) async {
    return _apiService.post<TaskModel>(
      ApiEndpoints.tasks,
      data: payload,
      fromJson: (json) => TaskModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<TaskModel>> updateTask(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _apiService.put<TaskModel>(
      ApiEndpoints.taskDetail(id),
      data: payload,
      fromJson: (json) => TaskModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<dynamic>> deleteTask(String id) async {
    return _apiService.delete<dynamic>(ApiEndpoints.taskDetail(id));
  }
}
