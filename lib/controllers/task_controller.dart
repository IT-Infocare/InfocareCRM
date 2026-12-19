import 'package:get/get.dart';
import '../models/api_response.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/task_service.dart';

import 'auth_controller.dart';

class TaskController extends GetxController {
  final TaskService _taskService = TaskService(Get.find<ApiService>());

  final RxBool isLoading = true.obs;
  final RxList<TaskModel> tasks = <TaskModel>[].obs;
  final RxString selectedStatusFilter = 'All'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchTasks();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => fetchTasks());
    }
  }

  Future<void> fetchTasks() async {
    if (tasks.isEmpty) {
      isLoading.value = true;
    }
    try {
      final selectedBranch = Get.isRegistered<AuthController>()
          ? AuthController.to.selectedBranch.value
          : 'All';
      final filter = Get.isRegistered<AuthController>()
          ? AuthController.to.resolveBranchFilter(selectedBranch)
          : null;
      Future<ApiResponse<List<TaskModel>>> run(String? b) =>
          _taskService.getTasks(
            status: selectedStatusFilter.value != 'All'
                ? selectedStatusFilter.value
                : null,
            branch: b,
          );
      final res = Get.isRegistered<AuthController>()
          ? await AuthController.to.fetchMerged<TaskModel>(
              filter,
              run,
              (t) => t.id,
            )
          : await run(filter);
      if (res.success && res.data != null) {
        tasks.assignAll(res.data!);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> updateTaskStatus(String id, String status) async {
    final res = await _taskService.updateTaskStatus(id, status);
    if (res.success && res.data != null) {
      final index = tasks.indexWhere((t) => t.id == id);
      if (index != -1) {
        tasks[index] = res.data!;
      }
      if (selectedStatusFilter.value != 'All') {
        await fetchTasks();
      }
      Get.snackbar('Success', 'Task status updated');
    }
  }

  Future<bool> createTask(Map<String, dynamic> payload) async {
    final res = await _taskService.createTask(payload);
    if (res.success && res.data != null) {
      tasks.insert(0, res.data!);
      Get.back();
      Get.snackbar('Success', 'Task created');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create task');
    return false;
  }

  Future<bool> updateTask(String id, Map<String, dynamic> payload) async {
    final res = await _taskService.updateTask(id, payload);
    if (res.success && res.data != null) {
      final index = tasks.indexWhere((t) => t.id == id);
      if (index != -1) tasks[index] = res.data!;
      Get.snackbar('Success', 'Task updated');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update task');
    return false;
  }

  Future<bool> deleteTask(String id) async {
    final res = await _taskService.deleteTask(id);
    if (res.success) {
      tasks.removeWhere((t) => t.id == id);
      Get.snackbar('Success', 'Task deleted');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete task');
    return false;
  }
}
