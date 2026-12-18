import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../controllers/report_controller.dart';
import '../../models/analytics_snapshot.dart';
import '../../utils/currency_utils.dart';
import '../../utils/date_utils.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_sidebar.dart';
import '../../widgets/charts.dart';
import '../../widgets/loading_widget.dart';
import '../../widgets/stat_card.dart';

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = Get.put(ReportController());

    return Scaffold(
      body: Row(
        children: [
          const AppSidebar(currentRoute: AppRoutes.reports),
          Expanded(
            child: Column(
              children: [
                const AppHeader(title: 'Business Intelligence & Reports'),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value) {
                      return const LoadingWidget(
                        message: 'Generating analytical reports...',
                      );
                    }
                    final s = controller.snapshot.value;
                    if (s == null) {
                      return const Center(
                        child: Text('No report data available'),
                      );
                    }
                    return SingleChildScrollView(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _ReportFilterBar(controller: controller),
                          const SizedBox(height: 20),
                          ReportsBody(snapshot: s),
                        ],
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class ReportsBody extends StatelessWidget {
  final AnalyticsSnapshot snapshot;
  const ReportsBody({super.key, required this.snapshot});

  @override
  Widget build(BuildContext context) {
    final s = snapshot;
    String money(num v) => CurrencyUtils.formatCompact(v);
    final kpis = [
      StatCard(
        title: 'Open Pipeline Value',
        value: money(s.openValue),
        icon: Icons.trending_up,
        accentColor: AppTheme.info,
        subtitle: '${s.openDeals.length} open deals',
      ),
      StatCard(
        title: 'Won Revenue',
        value: money(s.wonValue),
        icon: Icons.emoji_events_outlined,
        accentColor: AppTheme.success,
        subtitle: '${s.wonDeals.length} deals won',
      ),
      StatCard(
        title: 'Win Rate',
        value: '${s.winRate.toStringAsFixed(1)}%',
        icon: Icons.percent,
        accentColor: AppTheme.primaryTeal,
        subtitle: '${s.wonDeals.length} won / ${s.lostCount} lost',
      ),
      StatCard(
        title: 'Avg Deal Size',
        value: money(s.avgDealSize),
        icon: Icons.analytics_outlined,
        accentColor: AppTheme.warning,
        subtitle: 'Across ${s.deals.length} deals',
      ),
      StatCard(
        title: 'Quotes Sent',
        value: '${s.quotesSent}',
        icon: Icons.send_outlined,
        accentColor: AppTheme.primaryTeal,
        subtitle: 'Total value ${money(s.quotesValue)}',
      ),
      StatCard(
        title: 'Quote Approval Rate',
        value: '${s.approvalRate.toStringAsFixed(1)}%',
        icon: Icons.check_circle_outline,
        accentColor: AppTheme.success,
        subtitle: '${s.pendingApproval} pending approval',
      ),
      StatCard(
        title: 'Stalled Deals',
        value: '${s.stalledCount}',
        icon: Icons.hourglass_bottom,
        accentColor: s.stalledCount > 0 ? AppTheme.danger : AppTheme.success,
        subtitle: 'Need attention',
      ),
      StatCard(
        title: 'Quotes Expiring (7d)',
        value: '${s.expiringSoon}',
        icon: Icons.event_busy_outlined,
        accentColor: s.expiringSoon > 0 ? AppTheme.warning : AppTheme.success,
        subtitle: 'Follow up before expiry',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Performance Overview',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.textPrimary,
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, c) {
            final cols = c.maxWidth >= 1100 ? 4 : (c.maxWidth >= 700 ? 2 : 1);
            const gap = 16.0;
            final w = (c.maxWidth - gap * (cols - 1)) / cols;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: kpis
                  .map((k) => SizedBox(width: w, height: 96, child: k))
                  .toList(),
            );
          },
        ),
        const SizedBox(height: 24),
        ChartGrid(
          children: [
            ChartCard(
              title: 'Sales Funnel',
              subtitle: 'Deals by pipeline stage',
              child: HBarChart(
                data: s.dealsByStage,
                format: (v) => '${v.toInt()}',
              ),
            ),
            ChartCard(
              title: 'Leads by Source',
              subtitle: 'Where deals come from',
              child: DonutChart(data: s.leadsBySource, centerLabel: 'deals'),
            ),
            ChartCard(
              title: 'New Deals per Month',
              subtitle: 'Last 6 months',
              child: ColumnChart(
                data: s.newDealsPerMonth,
                format: (v) => v.toInt().toString(),
              ),
            ),
            ChartCard(
              title: 'Quotation Value per Month',
              subtitle: 'Last 6 months (AED)',
              child: ColumnChart(
                data: s.quoteValuePerMonth,
                format: compactNumber,
                color: AppTheme.info,
              ),
            ),
            ChartCard(
              title: 'Quotation Status',
              subtitle: 'All quotations',
              child: DonutChart(data: s.quotesByStatus, centerLabel: 'quotes'),
            ),
            ChartCard(
              title: 'Open Pipeline Value by Branch',
              child: HBarChart(
                data: s.openValueByBranch,
                format: (v) => 'AED ${compactNumber(v)}',
                prettify: false,
              ),
            ),
            ChartCard(
              title: 'Win Rate by Sales Executive',
              child: HBarChart(
                data: s.winRateByOwner,
                format: (v) => '${v.toStringAsFixed(1)}%',
                prettify: false,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _ReportFilterBar extends StatelessWidget {
  final ReportController controller;
  const _ReportFilterBar({required this.controller});

  static const _months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  String _fmt(DateTime? d) =>
      d == null ? 'Any' : AppDateUtils.formatFormDate(d);

  Future<void> _pick(BuildContext context, bool isFrom) async {
    final now = DateTime.now();
    final current = isFrom
        ? controller.dateFrom.value
        : controller.dateTo.value;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? now,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 1, 12, 31),
    );
    if (picked == null) return;
    if (isFrom) {
      controller.setDateRange(picked, controller.dateTo.value);
    } else {
      controller.setDateRange(controller.dateFrom.value, picked);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final months = List.generate(
      12,
      (i) => DateTime(now.year, now.month - i, 1),
    );
    return Obx(() {
      final from = controller.dateFrom.value;
      final to = controller.dateTo.value;
      final month = controller.selectedMonth.value;
      return Wrap(
        spacing: 12,
        runSpacing: 8,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: 180,
            child: DropdownButtonFormField<DateTime?>(
              initialValue: month == null
                  ? null
                  : months.cast<DateTime?>().firstWhere(
                      (m) => m == month,
                      orElse: () => null,
                    ),
              decoration: const InputDecoration(
                labelText: 'Month',
                isDense: true,
              ),
              items: [
                const DropdownMenuItem<DateTime?>(
                  value: null,
                  child: Text('All time'),
                ),
                ...months.map(
                  (m) => DropdownMenuItem<DateTime?>(
                    value: m,
                    child: Text('${_months[m.month - 1]} ${m.year}'),
                  ),
                ),
              ],
              onChanged: controller.setMonth,
            ),
          ),
          OutlinedButton.icon(
            onPressed: () => _pick(context, true),
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text('From: ${_fmt(from)}'),
          ),
          OutlinedButton.icon(
            onPressed: () => _pick(context, false),
            icon: const Icon(Icons.calendar_today_outlined, size: 16),
            label: Text('To: ${_fmt(to)}'),
          ),
          if (from != null || to != null)
            TextButton(
              onPressed: controller.clearFilters,
              child: const Text('Clear'),
            ),
          ElevatedButton.icon(
            onPressed: () {
              if (!controller.downloadExcel()) {
                Get.snackbar(
                  'Download unavailable',
                  'Excel download is only supported in the web app.',
                );
              }
            },
            icon: const Icon(Icons.table_view_outlined, size: 16),
            label: const Text('Download Excel'),
          ),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppTheme.primaryTeal,
              side: const BorderSide(color: AppTheme.primaryTeal),
            ),
            onPressed: controller.isExportingPdf.value
                ? null
                : () async {
                    final ok = await controller.downloadPdf();
                    if (!ok) {
                      Get.snackbar(
                        'Download unavailable',
                        'PDF download is only supported in the web app.',
                      );
                    }
                  },
            icon: controller.isExportingPdf.value
                ? const SizedBox(
                    width: 14,
                    height: 14,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 16),
            label: Text(
              controller.isExportingPdf.value
                  ? 'Generating PDF...'
                  : 'Download PDF',
            ),
          ),
        ],
      );
    });
  }
}
