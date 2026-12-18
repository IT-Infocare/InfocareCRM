import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../services/api_service.dart';
import '../services/pipeline_service.dart';
import '../services/quotation_service.dart';
import '../utils/report_exporter.dart';
import 'deal_model.dart';
import 'quotation_model.dart';

/// KPI and chart figures computed from real pipeline + quotation data for the
/// selected branch (or all assigned branches combined).
class AnalyticsSnapshot {
  final List<DealModel> deals;
  final List<QuotationModel> quotes;

  AnalyticsSnapshot(this.deals, this.quotes);

  static const stageOrder = [
    'new',
    'contacted',
    'site_survey',
    'quotation_sent',
    'negotiation',
    'won',
    'lost',
  ];

  static Future<AnalyticsSnapshot> load({String? branch}) async {
    final api = Get.find<ApiService>();
    final pipeline = PipelineService(api);
    final quotations = QuotationService(api);
    final auth = Get.isRegistered<AuthController>() ? AuthController.to : null;
    final active = branch ?? auth?.selectedBranch.value;
    final filter = auth != null
        ? auth.resolveBranchFilter(active)
        : (active != 'All' ? active : null);

    final dealsRes = auth != null
        ? await auth.fetchMerged<DealModel>(
            filter,
            (b) => pipeline.getPipelineDeals(branch: b),
            (d) => d.id,
          )
        : await pipeline.getPipelineDeals(branch: filter);
    final quotesRes = auth != null
        ? await auth.fetchMerged<QuotationModel>(
            filter,
            (b) => quotations.getQuotations(branch: b),
            (q) => q.id,
          )
        : await quotations.getQuotations(branch: filter);
    return AnalyticsSnapshot(dealsRes.data ?? [], quotesRes.data ?? []);
  }

  /// Returns a snapshot limited to items created within [from]..[to]
  /// (inclusive, whole days). Null bounds are open-ended.
  AnalyticsSnapshot filtered({DateTime? from, DateTime? to}) {
    if (from == null && to == null) return this;
    final start = from == null
        ? null
        : DateTime(from.year, from.month, from.day);
    final end = to == null
        ? null
        : DateTime(to.year, to.month, to.day).add(const Duration(days: 1));
    bool inRange(DateTime d) =>
        (start == null || !d.isBefore(start)) &&
        (end == null || d.isBefore(end));
    return AnalyticsSnapshot(
      deals.where((d) => inRange(d.createdAt)).toList(),
      quotes.where((q) => inRange(q.createdAt)).toList(),
    );
  }

  static String _csv(Object? v) {
    final t = (v ?? '').toString();
    return t.contains(RegExp(r'[",\n\r]')) ? '"${t.replaceAll('"', '""')}"' : t;
  }

  /// CSV of deals (lead generation) followed by quotations.
  String toCsv() {
    final b = StringBuffer('Deals\r\n');
    b.writeln(
      'Created,Customer,Company,Requirement,Source,Stage,Branch,Owner,Value',
    );
    for (final d in deals) {
      b.writeln(
        [
          d.createdAt.toIso8601String().substring(0, 10),
          d.customerName,
          d.companyName,
          d.requirement,
          d.source,
          d.stage,
          ReportExporter.cleanBranch(d.branch),
          d.ownerName,
          d.estimatedValue,
        ].map(_csv).join(','),
      );
    }
    b.writeln();
    b.writeln('Quotations');
    b.writeln('Created,Number,Customer,Status,Prepared By,Total');
    for (final q in quotes) {
      b.writeln(
        [
          q.createdAt.toIso8601String().substring(0, 10),
          q.quotationNumber,
          q.customerName,
          q.status,
          q.preparedBy,
          q.totalAmount,
        ].map(_csv).join(','),
      );
    }
    return b.toString();
  }

  static String _stage(DealModel d) => d.stage.toLowerCase();
  bool _isOpen(DealModel d) => _stage(d) != 'won' && _stage(d) != 'lost';

  List<DealModel> get openDeals => deals.where(_isOpen).toList();
  List<DealModel> get wonDeals =>
      deals.where((d) => _stage(d) == 'won').toList();
  int get lostCount => deals.where((d) => _stage(d) == 'lost').length;

  num get openValue => openDeals.fold(0, (a, d) => a + d.estimatedValue);
  num get wonValue => wonDeals.fold(0, (a, d) => a + d.estimatedValue);
  double get winRate => (wonDeals.length + lostCount) == 0
      ? 0
      : wonDeals.length * 100 / (wonDeals.length + lostCount);
  num get avgDealSize => deals.isEmpty
      ? 0
      : deals.fold<num>(0, (a, d) => a + d.estimatedValue) / deals.length;
  int get stalledCount => openDeals.where((d) => d.isStalled).length;

  int get quotesSent => quotes.where((q) => q.status != 'draft').length;
  int get quotesApproved => quotes
      .where((q) => ['approved', 'sent', 'accepted'].contains(q.status))
      .length;
  double get approvalRate =>
      quotesSent == 0 ? 0 : quotesApproved * 100 / quotesSent;
  num get quotesValue => quotes.fold(0, (a, q) => a + q.totalAmount);
  int get pendingApproval =>
      quotes.where((q) => q.status == 'pending_approval').length;
  int get expiringSoon {
    final limit = DateTime.now().add(const Duration(days: 7));
    return quotes
        .where(
          (q) =>
              ['sent', 'approved'].contains(q.status) &&
              q.validUntil.isAfter(DateTime.now()) &&
              q.validUntil.isBefore(limit),
        )
        .length;
  }

  /// stage -> deal count, in pipeline order (only stages that exist or are core).
  Map<String, double> get dealsByStage {
    final m = {for (final s in stageOrder) s: 0.0};
    for (final d in deals) {
      m[_stage(d)] = (m[_stage(d)] ?? 0) + 1;
    }
    return m;
  }

  Map<String, double> get leadsBySource {
    final m = <String, double>{};
    for (final d in deals) {
      final k = d.source.isEmpty ? 'unknown' : d.source;
      m[k] = (m[k] ?? 0) + 1;
    }
    return m;
  }

  Map<String, double> get quotesByStatus {
    final m = <String, double>{};
    for (final q in quotes) {
      m[q.status] = (m[q.status] ?? 0) + 1;
    }
    return m;
  }

  Map<String, double> get openValueByBranch {
    final m = <String, double>{};
    for (final d in openDeals) {
      final cleaned = ReportExporter.cleanBranch(d.branch);
      final k = cleaned == '-' || cleaned.isEmpty ? 'Unassigned' : cleaned;
      m[k] = (m[k] ?? 0) + d.estimatedValue.toDouble();
    }
    return m;
  }

  /// Won-rate per owner (won / all their deals), as a percentage.
  Map<String, double> get winRateByOwner {
    final grouped = <String, List<DealModel>>{};
    for (final d in deals) {
      grouped
          .putIfAbsent(
            d.ownerName.isEmpty ? 'Unassigned' : d.ownerName,
            () => [],
          )
          .add(d);
    }
    return {
      for (final e in grouped.entries)
        e.key:
            e.value.where((d) => _stage(d) == 'won').length *
            100 /
            e.value.length,
    };
  }

  /// Last 6 months: label -> value, via [pick] on items created in that month.
  List<MapEntry<String, double>> _monthly(Iterable<(DateTime, double)> items) {
    final now = DateTime.now();
    const names = [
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
    return List.generate(6, (i) {
      final m = DateTime(now.year, now.month - (5 - i), 1);
      final total = items
          .where((e) => e.$1.year == m.year && e.$1.month == m.month)
          .fold(0.0, (a, e) => a + e.$2);
      return MapEntry(names[m.month - 1], total);
    });
  }

  List<MapEntry<String, double>> get newDealsPerMonth =>
      _monthly(deals.map((d) => (d.createdAt, 1.0)));
  List<MapEntry<String, double>> get quoteValuePerMonth =>
      _monthly(quotes.map((q) => (q.createdAt, q.totalAmount.toDouble())));
}
