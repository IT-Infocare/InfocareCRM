import 'package:get/get.dart';
import '../models/follow_up_model.dart';
import '../services/api_service.dart';
import '../services/dashboard_service.dart';
import 'auth_controller.dart';

/// Shared by the Calendar screen and the dashboard follow-up views.
class FollowUpController extends GetxController {
  static const String dashboardTag = 'dashboard_followups';

  final DashboardService _service = DashboardService(Get.find<ApiService>());

  FollowUpController({bool initialMineOnly = false}) {
    mineOnly.value = initialMineOnly;
  }

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;
  final RxBool mineOnly = false.obs;
  final Rx<FollowUpsData> data = FollowUpsData().obs;

  @override
  void onInit() {
    super.onInit();
    load();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => load());
      ever(AuthController.to.currentUser, (_) => load());
    }
  }

  void setMineOnly(bool value) {
    if (mineOnly.value == value) return;
    mineOnly.value = value;
    load();
  }

  Future<void> load({String? branch}) async {
    if (data.value.all.isEmpty) isLoading.value = true;
    errorMessage.value = '';
    try {
      final activeBranch =
          branch ??
          (Get.isRegistered<AuthController>()
              ? AuthController.to.selectedBranch.value
              : null);
      final effectiveBranch = Get.isRegistered<AuthController>()
          ? AuthController.to.resolveBranchFilter(activeBranch)
          : (activeBranch != 'All' ? activeBranch : null);

      // Multi-branch user selecting "All My Branches": query each branch and merge.
      if (Get.isRegistered<AuthController>() &&
          effectiveBranch != null &&
          effectiveBranch.contains(',')) {
        if (AuthController.to.branches.isEmpty) {
          await AuthController.to.fetchBranches();
        }
        final names = AuthController.to.assignedBranches;
        final results = await Future.wait(
          names.map(
            (b) => _service.getFollowUps(branch: b, mine: mineOnly.value),
          ),
        );
        final ok = results
            .where((r) => r.success && r.data != null)
            .map((r) => r.data!)
            .toList();
        if (ok.isNotEmpty) {
          data.value = _merge(ok);
          return;
        }
      }

      final res = await _service.getFollowUps(
        branch: effectiveBranch,
        mine: mineOnly.value,
      );
      if (res.success && res.data != null) {
        data.value = res.data!;
      } else {
        errorMessage.value = res.message ?? 'Failed to load follow-ups';
      }
    } finally {
      isLoading.value = false;
    }
  }

  FollowUpsData _merge(List<FollowUpsData> list) {
    List<FollowUpItem> dedupSort(
      Iterable<FollowUpItem> Function(FollowUpsData) pick,
    ) {
      final seen = <String>{};
      final out = <FollowUpItem>[];
      for (final d in list) {
        for (final item in pick(d)) {
          if (seen.add('${item.kind}:${item.id}')) out.add(item);
        }
      }
      out.sort((a, b) => a.dueAt.compareTo(b.dueAt));
      return out;
    }

    return FollowUpsData(
      overdue: dedupSort((d) => d.overdue),
      today: dedupSort((d) => d.today),
      upcoming: dedupSort((d) => d.upcoming),
    );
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
