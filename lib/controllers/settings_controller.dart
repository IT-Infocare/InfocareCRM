import 'package:get/get.dart';
import 'auth_controller.dart';
import '../models/api_response.dart';
import '../models/branch_model.dart';
import '../models/company_model.dart';
import '../models/industry_model.dart';
import '../models/product_bundle_model.dart';
import '../models/product_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/settings_service.dart';

class SettingsController extends GetxController {
  final SettingsService _settingsService = SettingsService(
    Get.find<ApiService>(),
  );

  final RxBool isLoading = true.obs;
  final RxList<UserModel> users = <UserModel>[].obs;
  final RxList<CompanyModel> companies = <CompanyModel>[].obs;
  final RxList<BranchModel> branches = <BranchModel>[].obs;
  final RxList<IndustryModel> industries = <IndustryModel>[].obs;
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxList<ProductBundleModel> productBundles = <ProductBundleModel>[].obs;
  final RxInt selectedTabIndex = 0.obs;

  @override
  void onInit() {
    super.onInit();
    loadSettingsData();
  }

  Future<void> loadSettingsData() async {
    isLoading.value = true;
    try {
      final results = await Future.wait([
        _settingsService.getUsers(),
        _settingsService.getCompanies(),
        _settingsService.getBranches(),
        _settingsService.getProducts(),
        _settingsService.getProductBundles(),
        _settingsService.getIndustries(),
      ]);

      final uRes = results[0] as ApiResponse<List<UserModel>>;
      if (uRes.success && uRes.data != null) users.assignAll(uRes.data!);

      final cRes = results[1] as ApiResponse<List<CompanyModel>>;
      if (cRes.success && cRes.data != null) companies.assignAll(cRes.data!);

      final bRes = results[2] as ApiResponse<List<BranchModel>>;
      if (bRes.success && bRes.data != null) {
        branches.assignAll(bRes.data!);
        if (Get.isRegistered<AuthController>()) {
          AuthController.to.branches.assignAll(bRes.data!);
        }
      }

      final pRes = results[3] as ApiResponse<List<ProductModel>>;
      if (pRes.success && pRes.data != null) {
        // Database is the source of truth, including when empty.
        products.assignAll(pRes.data!);
      }

      final pbRes = results[4] as ApiResponse<List<ProductBundleModel>>;
      if (pbRes.success && pbRes.data != null) {
        productBundles.assignAll(pbRes.data!);
      }

      final iRes = results[5] as ApiResponse<List<IndustryModel>>;
      if (iRes.success && iRes.data != null) _setIndustries(iRes.data!);
    } catch (_) {
      // keep current data on network failure
    } finally {
      isLoading.value = false;
    }
  }

  String getCompanyName(String companyId) {
    if (companyId.isEmpty) {
      return companies.isNotEmpty ? companies.first.name : 'InfoCare Systems';
    }
    final found = companies.where((c) => c.id == companyId).firstOrNull;
    return found?.name ??
        (companies.isNotEmpty ? companies.first.name : 'InfoCare Systems');
  }

  Future<bool> createCompany(Map<String, dynamic> payload) async {
    final res = await _settingsService.createCompany(payload);
    if (res.success && res.data != null) {
      companies.insert(0, res.data!);
      Get.back();
      Get.snackbar(
        'Success',
        'Parent Company "${res.data!.name}" created successfully',
      );
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create company');
    return false;
  }

  Future<bool> updateCompany(String id, Map<String, dynamic> payload) async {
    final res = await _settingsService.updateCompany(id, payload);
    if (res.success && res.data != null) {
      final index = companies.indexWhere((c) => c.id == id);
      if (index != -1) {
        companies[index] = res.data!;
      }
      Get.back();
      Get.snackbar('Success', 'Company updated successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update company');
    return false;
  }

  Future<bool> deleteCompany(String id) async {
    final res = await _settingsService.deleteCompany(id);
    if (res.success) {
      companies.removeWhere((c) => c.id == id);
      Get.snackbar('Success', 'Company removed');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete company');
    return false;
  }

  Future<bool> createProduct(Map<String, dynamic> payload) async {
    final res = await _settingsService.createProduct(payload);
    if (res.success && res.data != null) {
      products.insert(0, res.data!);
      Get.back();
      Get.snackbar('Success', 'Product catalog updated');
      return true;
    }
    return false;
  }

  Future<bool> createUser(Map<String, dynamic> payload) async {
    final res = await _settingsService.createUser(payload);
    if (res.success && res.data != null) {
      users.insert(0, res.data!);
      Get.back();
      Get.snackbar('Success', 'New user account created');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create user');
    return false;
  }

  Future<bool> updateUser(String id, Map<String, dynamic> payload) async {
    final res = await _settingsService.updateUser(id, payload);
    if (res.success && res.data != null) {
      final index = users.indexWhere((u) => u.id == id);
      if (index != -1) {
        users[index] = res.data!;
      }
      Get.back();
      Get.snackbar('Success', 'User updated successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update user');
    return false;
  }

  Future<bool> deleteUser(String id) async {
    final res = await _settingsService.deleteUser(id);
    if (res.success) {
      users.removeWhere((u) => u.id == id);
      Get.snackbar('Success', 'User deleted successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete user');
    return false;
  }

  Future<bool> createBranch(Map<String, dynamic> payload) async {
    final res = await _settingsService.createBranch(payload);
    if (res.success && res.data != null) {
      branches.insert(0, res.data!);
      if (Get.isRegistered<AuthController>()) {
        AuthController.to.branches.insert(0, res.data!);
      }
      Get.back();
      Get.snackbar('Success', 'New branch created successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create branch');
    return false;
  }

  Future<bool> updateBranch(String id, Map<String, dynamic> payload) async {
    final res = await _settingsService.updateBranch(id, payload);
    if (res.success && res.data != null) {
      final index = branches.indexWhere((b) => b.id == id);
      if (index != -1) {
        branches[index] = res.data!;
      }
      if (Get.isRegistered<AuthController>()) {
        final aIdx = AuthController.to.branches.indexWhere((b) => b.id == id);
        if (aIdx != -1) {
          AuthController.to.branches[aIdx] = res.data!;
        }
      }
      Get.back();
      Get.snackbar('Success', 'Branch updated successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update branch');
    return false;
  }

  Future<bool> deleteBranch(String id) async {
    final res = await _settingsService.deleteBranch(id);
    if (res.success) {
      branches.removeWhere((b) => b.id == id);
      if (Get.isRegistered<AuthController>()) {
        AuthController.to.branches.removeWhere((b) => b.id == id);
      }
      Get.snackbar('Success', 'Branch deleted successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete branch');
    return false;
  }

  // ---------------- Industry Master ----------------
  void _setIndustries(List<IndustryModel> list) {
    final sorted = List<IndustryModel>.of(list)
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    industries.assignAll(sorted);
    if (Get.isRegistered<AuthController>()) {
      AuthController.to.industries.assignAll(sorted);
    }
  }

  Future<bool> createIndustry(Map<String, dynamic> payload) async {
    final created = await AuthController.to.createIndustry(payload);
    if (created == null) return false;
    _setIndustries(AuthController.to.industries);
    return true;
  }

  Future<bool> updateIndustry(
    String id,
    Map<String, dynamic> payload, {
    bool showSnackbar = true,
  }) async {
    final res = await _settingsService.updateIndustry(id, payload);
    if (res.success && res.data != null) {
      _setIndustries(
        industries.map((i) => i.id == id ? res.data! : i).toList(),
      );
      if (showSnackbar) {
        Get.snackbar('Success', 'Industry updated successfully');
      }
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update industry');
    return false;
  }

  Future<bool> deleteIndustry(String id) async {
    final res = await _settingsService.deleteIndustry(id);
    if (res.success) {
      _setIndustries(industries.where((i) => i.id != id).toList());
      Get.snackbar('Success', 'Industry deleted successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete industry');
    return false;
  }
}
