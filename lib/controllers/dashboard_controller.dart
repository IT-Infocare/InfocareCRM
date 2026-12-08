import 'package:get/get.dart';
import '../models/analytics_snapshot.dart';
import '../models/api_response.dart';
import '../models/task_model.dart';
import '../services/api_service.dart';
import '../services/dashboard_service.dart';

import 'auth_controller.dart';

class DashboardController extends GetxController {
  final DashboardService _dashboardService = DashboardService(
    Get.find<ApiService>(),
  );

  // In-memory cache across route navigations
  static DashboardOverviewData? _cachedOverview;

  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final Rxn<DashboardSummaryData> summary = Rxn<DashboardSummaryData>();
  final RxMap<String, int> leadsBySource = <String, int>{}.obs;
  final RxList<TaskModel> todayFollowUps = <TaskModel>[].obs;
  final RxString morningBriefing = ''.obs;
  final RxString errorMessage = ''.obs;
  final Rxn<AnalyticsSnapshot> analytics = Rxn<AnalyticsSnapshot>();

  @override
  void onInit() {
    super.onInit();
    // Hydrate immediately from cache if available
    if (_cachedOverview != null) {
      summary.value = _cachedOverview!.summary;
      leadsBySource.assignAll(_cachedOverview!.leadsBySource);
      todayFollowUps.assignAll(_cachedOverview!.followUps);
      morningBriefing.value = _cachedOverview!.briefing;
      isLoading.value = false;
    } else {
      // Initialize with instant baseline to prevent blocking full-screen loader
      summary.value = DashboardSummaryData(
        newLeadsThisWeek: 0,
        openPipelineValue: 0,
        quotesAwaitingReply: 0,
        followUpsDue: 0,
      );
    }

    loadDashboardData();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => loadDashboardData());
      ever(AuthController.to.branches, (_) {
        if (AuthController.to.selectedBranch.value ==
            AuthController.allMyBranches) {
          loadDashboardData();
        }
      });
    }
  }

  Future<void> loadDashboardData({String? branch}) async {
    final activeBranch =
        branch ??
        (Get.isRegistered<AuthController>()
            ? AuthController.to.selectedBranch.value
            : null);
    final effectiveBranch = Get.isRegistered<AuthController>()
        ? AuthController.to.resolveBranchFilter(activeBranch)
        : (activeBranch != 'All' ? activeBranch : null);

    isSyncing.value = true;
    errorMessage.value = '';
    AnalyticsSnapshot.load(
      branch: branch,
    ).then<void>((a) => analytics.value = a, onError: (_) {});

    try {
      // 0. Multi-branch selection: query each assigned branch separately and merge.
      if (Get.isRegistered<AuthController>() &&
          effectiveBranch != null &&
          effectiveBranch.contains(',')) {
        if (AuthController.to.branches.isEmpty) {
          await AuthController.to.fetchBranches();
        }
        final names = AuthController.to.assignedBranches;
        final results = await Future.wait(
          names.map((b) => _dashboardService.getOverview(branch: b)),
        );
        final ok = results
            .where((r) => r.success && r.data != null)
            .map((r) => r.data!)
            .toList();
        if (ok.isNotEmpty) {
          final merged = _merge(ok);
          _cachedOverview = merged;
          summary.value = merged.summary;
          leadsBySource.assignAll(merged.leadsBySource);
          todayFollowUps.assignAll(merged.followUps);
          morningBriefing.value = merged.briefing;
          return;
        }
      }

      // 1. Attempt ultra-fast single consolidated overview endpoint
      final overviewRes = await _dashboardService.getOverview(
        branch: effectiveBranch,
      );
      if (overviewRes.success && overviewRes.data != null) {
        final data = overviewRes.data!;
        _cachedOverview = data;
        summary.value = data.summary;
        leadsBySource.assignAll(data.leadsBySource);
        todayFollowUps.assignAll(data.followUps);
        morningBriefing.value = data.briefing;
        return;
      }

      // 2. Fallback to individual endpoints if overview is unavailable
      final results = await Future.wait([
        _dashboardService.getSummary(branch: effectiveBranch),
        _dashboardService.getLeadsBySource(branch: effectiveBranch),
        _dashboardService.getTodayFollowUps(branch: effectiveBranch),
        _dashboardService.getMorningBriefing(branch: effectiveBranch),
      ]);

      final summaryRes = results[0] as ApiResponse<DashboardSummaryData>;
      if (summaryRes.success && summaryRes.data != null) {
        summary.value = summaryRes.data;
      }

      final sourceRes = results[1] as ApiResponse<Map<String, int>>;
      if (sourceRes.success && sourceRes.data != null) {
        leadsBySource.assignAll(sourceRes.data!);
      }

      final followUpsRes = results[2] as ApiResponse<List<TaskModel>>;
      if (followUpsRes.success && followUpsRes.data != null) {
        todayFollowUps.assignAll(followUpsRes.data!);
      }

      final briefingRes = results[3] as ApiResponse<String>;
      if (briefingRes.success && briefingRes.data != null) {
        morningBriefing.value = briefingRes.data!;
      }
    } catch (e) {
      errorMessage.value = 'Failed to load dashboard data: $e';
    } finally {
      isLoading.value = false;
      isSyncing.value = false;
    }
  }

  DashboardOverviewData _merge(List<DashboardOverviewData> list) {
    int sumI(int Function(DashboardSummaryData) f) =>
        list.fold(0, (a, d) => a + f(d.summary));
    final sources = <String, int>{};
    final followUps = <TaskModel>[];
    final seen = <String>{};
    for (final d in list) {
      d.leadsBySource.forEach((k, v) => sources[k] = (sources[k] ?? 0) + v);
      for (final t in d.followUps) {
        if (seen.add(t.id)) followUps.add(t);
      }
    }
    followUps.sort((a, b) => a.dueDate.compareTo(b.dueDate));
    return DashboardOverviewData(
      summary: DashboardSummaryData(
        newLeadsThisWeek: sumI((s) => s.newLeadsThisWeek),
        openPipelineValue: list.fold<num>(
          0,
          (a, d) => a + d.summary.openPipelineValue,
        ),
        quotesAwaitingReply: sumI((s) => s.quotesAwaitingReply),
        followUpsDue: sumI((s) => s.followUpsDue),
        totalLeads: sumI((s) => s.totalLeads),
        totalCustomers: sumI((s) => s.totalCustomers),
        openDealsCount: sumI((s) => s.openDealsCount),
        totalQuotations: sumI((s) => s.totalQuotations),
        currency: list.first.summary.currency,
      ),
      leadsBySource: sources,
      followUps: followUps,
      briefing: list.first.briefing,
    );
  }
}
