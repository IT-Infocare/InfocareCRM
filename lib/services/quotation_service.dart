import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import '../models/quotation_model.dart';
import 'api_service.dart';

class QuotationService {
  final ApiService _apiService;

  QuotationService(this._apiService);

  Future<ApiResponse<List<QuotationModel>>> getQuotations({
    String? search,
    String? status,
    String? branch,
  }) async {
    return _apiService.get<List<QuotationModel>>(
      ApiEndpoints.quotations,
      queryParameters: {
        if (search != null) 'search': search,
        if (status != null) 'status': status,
        if (branch != null) 'branch': branch,
      },
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => QuotationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<QuotationModel>> getQuotationById(String id) async {
    return _apiService.get<QuotationModel>(
      ApiEndpoints.quotationDetail(id),
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<QuotationModel>> submitApproval(String id) async {
    return _apiService.post<QuotationModel>(
      ApiEndpoints.quotationSubmitApproval(id),
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<QuotationModel>> approveQuotation(String id) async {
    return _apiService.post<QuotationModel>(
      ApiEndpoints.quotationApprove(id),
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<QuotationModel>> regenerateAiDraft(String id) async {
    return _apiService.post<QuotationModel>(
      ApiEndpoints.quotationRegenerateAiDraft(id),
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<QuotationModel>> createQuotation(
    Map<String, dynamic> payload,
  ) async {
    return _apiService.post<QuotationModel>(
      ApiEndpoints.quotations,
      data: payload,
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }

  Future<ApiResponse<QuotationModel>> updateQuotation(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return _apiService.put<QuotationModel>(
      ApiEndpoints.quotationDetail(id),
      data: payload,
      fromJson: (json) => QuotationModel.fromJson(json as Map<String, dynamic>),
    );
  }
}
