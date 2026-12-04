import '../config/api_endpoints.dart';
import '../models/api_response.dart';
import '../models/campaign_model.dart';
import 'api_service.dart';

class CampaignService {
  final ApiService _apiService;

  CampaignService(this._apiService);

  Future<ApiResponse<List<CampaignModel>>> getCampaigns() async {
    return _apiService.get<List<CampaignModel>>(
      ApiEndpoints.campaigns,
      fromJson: (json) => (json as List<dynamic>)
          .map((e) => CampaignModel.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
