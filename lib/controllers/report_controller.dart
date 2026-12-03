import 'package:get/get.dart';
import '../models/analytics_snapshot.dart';
import '../utils/file_download.dart';
import 'auth_controller.dart';

/// Loads report figures for the selected branch (or all assigned branches).
class ReportController extends GetxController {
  final RxBool isLoading = true.obs;
  final Rxn<AnalyticsSnapshot> snapshot = Rxn<AnalyticsSnapshot>();

  AnalyticsSnapshot? _raw;
  final Rxn<DateTime> dateFrom = Rxn<DateTime>();
  final Rxn<DateTime> dateTo = Rxn<DateTime>();

  /// First day of the selected month, or null when a custom/no range is used.
  final Rxn<DateTime> selectedMonth = Rxn<DateTime>();

  void _applyFilter() {
    snapshot.value = _raw?.filtered(from: dateFrom.value, to: dateTo.value);
  }

  void setDateRange(DateTime? from, DateTime? to) {
    if (from != null && to != null && to.isBefore(from)) {
      final t = from;
      from = to;
      to = t;
    }
    selectedMonth.value = null;
    dateFrom.value = from;
    dateTo.value = to;
    _applyFilter();
  }

  void setMonth(DateTime? month) {
    selectedMonth.value = month == null
        ? null
        : DateTime(month.year, month.month, 1);
    dateFrom.value = selectedMonth.value;
    dateTo.value = month == null
        ? null
        : DateTime(month.year, month.month + 1, 0);
    _applyFilter();
  }

  void clearFilters() => setMonth(null);

  bool get hasDateFilter => dateFrom.value != null || dateTo.value != null;

  /// Returns false when the platform cannot download or there is no data.
  bool downloadCsv() {
    final s = snapshot.value;
    if (s == null) return false;
    final stamp = DateTime.now().toIso8601String().substring(0, 10);
    return downloadTextFile('crm_report_$stamp.csv', s.toCsv());
  }

  @override
  void onInit() {
    super.onInit();
    fetchReports();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => fetchReports());
      ever(AuthController.to.branches, (_) => fetchReports());
    }
  }

  Future<void> fetchReports({String? branch}) async {
    isLoading.value = true;
    try {
      _raw = await AnalyticsSnapshot.load(branch: branch);
      _applyFilter();
    } finally {
      isLoading.value = false;
    }
  }
}
