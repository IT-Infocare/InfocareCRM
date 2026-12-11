import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import '../config/app_routes.dart';
import '../models/api_response.dart';
import '../models/branch_model.dart';
import '../models/industry_model.dart';
import '../models/pagination_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../models/designation_model.dart';
import '../services/auth_service.dart';
import '../services/designation_service.dart';
import '../services/settings_service.dart';
import '../utils/permission_utils.dart';

class AuthController extends GetxController {
  static AuthController get to => Get.find();

  final AuthService _authService = AuthService(Get.find<ApiService>());
  final SettingsService _settingsService = SettingsService(
    Get.find<ApiService>(),
  );
  final DesignationService _designationService = DesignationService(
    Get.find<ApiService>(),
  );

  /// Designation master (names stored as text on leads/customers).
  final RxList<DesignationModel> designations = <DesignationModel>[].obs;

  final RxBool isLoggedIn = false.obs;
  final RxBool isLoading = false.obs;
  final Rxn<UserModel> currentUser = Rxn<UserModel>();
  static const String allMyBranches = 'All My Branches';

  final RxString selectedBranch = 'All'.obs;
  final RxString errorMessage = ''.obs;

  final RxList<BranchModel> branches = <BranchModel>[].obs;
  final RxBool isLoadingBranches = false.obs;

  /// Industry master (shared by lead/customer forms and settings).
  final RxList<IndustryModel> industries = <IndustryModel>[].obs;

  @override
  void onInit() {
    super.onInit();
    // Default logged out state so Login page appears on startup
    isLoggedIn.value = false;
    currentUser.value = null;
    Get.find<ApiService>().onUnauthorized = _handleSessionExpired;
    fetchBranches();
    fetchIndustries();
    fetchDesignations();
  }

  /// Branch names assigned to the current user (short names where resolvable).
  List<String> get assignedBranches {
    final raw = (currentUser.value?.branch ?? '')
        .split(',')
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty);
    final seen = <String>{};
    final out = <String>[];
    for (final t in raw) {
      final m = branches.firstWhereOrNull(
        (b) =>
            b.id == t ||
            b.shortName.toLowerCase() == t.toLowerCase() ||
            b.displayShortName.toLowerCase() == t.toLowerCase() ||
            b.code.toLowerCase() == t.toLowerCase() ||
            b.name.toLowerCase() == t.toLowerCase() ||
            b.city.toLowerCase() == t.toLowerCase(),
      );
      final label = m?.displayShortName ?? t;
      if (seen.add(label.toLowerCase())) out.add(label);
    }
    return out;
  }

  /// Value to send as the `branch` filter: null = no restriction.
  String? resolveBranchFilter(String? selected) {
    if (selected == allMyBranches) return assignedBranches.join(',');
    if (selected == null || selected == 'All') {
      if (!PermissionUtils.canChangeBranchFilter(currentUser.value)) {
        final mine = assignedBranches;
        return mine.isEmpty ? null : mine.join(',');
      }
      return null;
    }
    return selected;
  }

  /// Active master branches this user may pick (all for privileged users,
  /// only assigned ones otherwise).
  List<BranchModel> get selectableBranches {
    final active = branches.where((b) => b.isActive).toList();
    if (PermissionUtils.canChangeBranchFilter(currentUser.value)) return active;
    final mine = assignedBranches.map((e) => e.toLowerCase()).toSet();
    return active
        .where((b) => mine.contains(b.displayShortName.toLowerCase()))
        .toList();
  }

  /// Branch to stamp on newly created records.
  String get defaultBranchForNewRecord {
    final sel = selectedBranch.value;
    if (sel != 'All' && sel != allMyBranches) return sel;
    final mine = assignedBranches;
    if (mine.isNotEmpty) return mine.first;
    return currentUser.value?.branch ?? '';
  }

  /// Runs [fetch] once for a normal filter, or once per assigned branch when
  /// [filter] is a multi-branch list, and merges the (de-duplicated) results.
  Future<ApiResponse<List<T>>> fetchMerged<T>(
    String? filter,
    Future<ApiResponse<List<T>>> Function(String? branch) fetch,
    String Function(T item) idOf,
  ) async {
    if (filter == null || !filter.contains(',')) return fetch(filter);
    if (branches.isEmpty) await fetchBranches();
    final names = assignedBranches;
    if (names.isEmpty) return fetch(filter);
    final results = await Future.wait(names.map(fetch));
    final ok = results.where((r) => r.success && r.data != null).toList();
    if (ok.isEmpty) return results.first;
    final seen = <String>{};
    final merged = <T>[];
    for (final r in ok) {
      for (final item in r.data!) {
        if (seen.add(idOf(item))) merged.add(item);
      }
    }
    final pages = ok
        .map((r) => r.pagination)
        .whereType<PaginationModel>()
        .toList();
    return ApiResponse<List<T>>(
      success: true,
      data: merged,
      pagination: pages.isEmpty
          ? null
          : PaginationModel(
              page: pages.first.page,
              limit: pages.first.limit,
              totalItems: pages.fold(0, (a, p) => a + p.totalItems),
              totalPages: pages.fold(
                1,
                (a, p) => p.totalPages > a ? p.totalPages : a,
              ),
            ),
    );
  }

  /// Creates an industry (available to every logged-in user) and returns it.
  Future<IndustryModel?> createIndustry(
    Map<String, dynamic> payload, {
    bool showSnackbar = true,
  }) async {
    final res = await _settingsService.createIndustry(payload);
    if (res.success && res.data != null) {
      final list = [...industries, res.data!]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      industries.assignAll(list);
      if (showSnackbar) {
        Get.snackbar('Success', 'Industry created successfully');
      }
      return res.data;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create industry');
    return null;
  }

  /// Display name for an industry id ('' when unknown/none).
  String industryName(String? id) {
    // Read the observable list first so an Obx calling this always has a dependency.
    final list = industries.toList();
    if (id == null || id.isEmpty) return '';
    for (final i in list) {
      if (i.id == id) return i.name;
    }
    return '';
  }

  Future<void> fetchDesignations() async {
    try {
      final res = await _designationService.getDesignations();
      if (res.success && res.data != null) {
        designations.assignAll(
          res.data!..sort(
            (a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()),
          ),
        );
      }
    } catch (e) {
      debugPrint('[AuthController] fetchDesignations error: $e');
    }
  }

  /// Creates a designation (available to every logged-in user) and returns it.
  Future<DesignationModel?> createDesignation(
    Map<String, dynamic> payload, {
    bool showSnackbar = true,
  }) async {
    final res = await _designationService.createDesignation(payload);
    if (res.success && res.data != null) {
      final list = [...designations, res.data!]
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      designations.assignAll(list);
      if (showSnackbar) {
        Get.snackbar('Success', 'Designation created successfully');
      }
      return res.data;
    }
    Get.snackbar('Error', res.message ?? 'Failed to create designation');
    return null;
  }

  Future<void> fetchIndustries() async {
    try {
      final res = await _settingsService.getIndustries();
      if (res.success && res.data != null) industries.assignAll(res.data!);
    } catch (e) {
      debugPrint('[AuthController] fetchIndustries error: $e');
    }
  }

  Future<void> fetchBranches() async {
    isLoadingBranches.value = true;
    try {
      final res = await _settingsService.getBranches();
      if (res.success && res.data != null && res.data!.isNotEmpty) {
        branches.assignAll(res.data!);
      }
    } catch (e) {
      debugPrint('[AuthController] fetchBranches error: $e');
    } finally {
      isLoadingBranches.value = false;
    }
  }

  Future<bool> login(String email, String password) async {
    isLoading.value = true;
    errorMessage.value = '';
    try {
      final res = await _authService.login(email, password);
      if (res.success && res.data != null) {
        final token = res.data!['token'] as String;
        final userJson = res.data!['user'] as Map<String, dynamic>;
        Get.find<ApiService>().setAuthToken(token);
        currentUser.value = UserModel.fromJson(userJson);
        final u = currentUser.value;
        if (PermissionUtils.canChangeBranchFilter(u)) {
          final b = (u?.branch ?? '').trim();
          selectedBranch.value = (b.isEmpty || b.contains(',')) ? 'All' : b;
        } else {
          final assigned = (u?.branch ?? '')
              .split(',')
              .map((e) => e.trim())
              .where((e) => e.isNotEmpty);
          selectedBranch.value = assignedBranches.length > 1
              ? allMyBranches
              : (assigned.isNotEmpty ? assigned.first : 'All');
        }
        fetchBranches();
        fetchIndustries();
        fetchDesignations();
        isLoggedIn.value = true;
        Get.offAllNamed(AppRoutes.dashboard);
        return true;
      } else {
        errorMessage.value = res.message ?? 'Login failed';
        return false;
      }
    } finally {
      isLoading.value = false;
    }
  }

  void _handleSessionExpired() {
    if (!isLoggedIn.value) return;
    Get.find<ApiService>().setAuthToken(null);
    currentUser.value = null;
    isLoggedIn.value = false;
    Get.offAllNamed(AppRoutes.login);
    Get.snackbar('Session expired', 'Please sign in again.');
  }

  Future<void> logout() async {
    await _authService.logout();
    Get.find<ApiService>().setAuthToken(null);
    currentUser.value = null;
    isLoggedIn.value = false;
    Get.offAllNamed(AppRoutes.login);
  }
}
