import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import '../models/designation_model.dart';
import 'api_service.dart';

class DesignationService {
  final ApiService _apiService;

  DesignationService(this._apiService);

  Future<ApiResponse<List<DesignationModel>>> getDesignations() {
    return _apiService.get<List<DesignationModel>>(
      ApiEndpoints.designations,
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => DesignationModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }

  Future<ApiResponse<DesignationModel>> createDesignation(
    Map<String, dynamic> payload,
  ) {
    return _apiService.post<DesignationModel>(
      ApiEndpoints.designations,
      data: payload,
      fromJson: (json) =>
          DesignationModel.fromJson(json as Map<String, dynamic>),
    );
  }
}
