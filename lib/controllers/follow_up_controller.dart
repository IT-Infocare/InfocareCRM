import 'package:get/get.dart';
import '../models/follow_up_model.dart';
import '../services/api_service.dart';
import '../services/dashboard_service.dart';

/// Shared by the Calendar screen and the dashboard follow-up strip.
class FollowUpController extends GetxController {
  final DashboardService _service = DashboardService(Get.find<ApiService>());

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final Rx<FollowUpsData> data = FollowUpsData().obs;

  @override
  void onInit() {
    super.onInit();
    load();
  }

  Future<void> load() async {
    if (data.value.all.isEmpty) isLoading.value = true;
    errorMessage.value = '';
    try {
      final res = await _service.getFollowUps();
      if (res.success && res.data != null) {
        data.value = res.data!;
      } else {
        errorMessage.value = res.message ?? 'Failed to load follow-ups';
      }
    } finally {
      isLoading.value = false;
    }
  }

  /// Items whose local due date falls on [day].
  List<FollowUpItem> itemsForDay(DateTime day) {
    return data.value.all
        .where(
          (i) =>
              i.dueAt.year == day.year &&
              i.dueAt.month == day.month &&
              i.dueAt.day == day.day,
        )
        .toList()
      ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
  }
}
