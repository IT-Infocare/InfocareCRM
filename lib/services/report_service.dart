import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import 'api_service.dart';

class ReportService {
  final ApiService _apiService;

  ReportService(this._apiService);

  Future<ApiResponse<Map<String, dynamic>>> getReportData({
    String? reportType,
    String? branch,
    DateTime? from,
    DateTime? to,
  }) async {
    return _apiService.get<Map<String, dynamic>>(
      ApiEndpoints.reportLeadsBySource,
      queryParameters: {
        if (reportType != null) 'type': reportType,
        if (branch != null) 'branch': branch,
        if (from != null) 'from': from.toIso8601String().substring(0, 10),
        if (to != null) 'to': to.toIso8601String().substring(0, 10),
      },
    );
  }
}
