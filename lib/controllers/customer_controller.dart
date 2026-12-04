import 'package:get/get.dart';
import '../models/customer_model.dart';
import '../services/api_service.dart';
import '../services/customer_service.dart';
import 'auth_controller.dart';

class CustomerController extends GetxController {
  final CustomerService _customerService = CustomerService(
    Get.find<ApiService>(),
  );

  final RxBool isLoading = true.obs;
  final RxList<CustomerModel> allCustomers = <CustomerModel>[].obs;
  final RxList<CustomerModel> customers = <CustomerModel>[].obs;
  final Rxn<CustomerModel> selectedCustomer = Rxn<CustomerModel>();
  final RxString searchQuery = ''.obs;

  @override
  void onInit() {
    super.onInit();
    fetchAllCustomers();
    fetchCustomers();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => fetchCustomers());
    }
  }

  static bool isBranchMatch(String? customerBranch, String selectedBranch) {
    if (selectedBranch == 'All') return true;
    if (selectedBranch == AuthController.allMyBranches) {
      final mine = Get.isRegistered<AuthController>()
          ? AuthController.to.assignedBranches
          : <String>[];
      return mine.isEmpty || mine.any((b) => isBranchMatch(customerBranch, b));
    }
    if (customerBranch == null || customerBranch.trim().isEmpty) return true;
    final cb = customerBranch.trim().toLowerCase();
    final sb = selectedBranch.trim().toLowerCase();
    if (cb == sb) return true;

    // Handle DXB / Dubai aliases
    final isDubaiSelected = sb.contains('dxb') || sb.contains('dubai');
    final isDubaiCustomer = cb.contains('dxb') || cb.contains('dubai');
    if (isDubaiSelected && isDubaiCustomer) return true;

    // Handle RAK aliases
    final isRakSelected = sb.contains('rak') || sb.contains('khaimah');
    final isRakCustomer = cb.contains('rak') || cb.contains('khaimah');
    if (isRakSelected && isRakCustomer) return true;

    // Handle Sharjah / FZC aliases
    final isShjSelected =
        sb.contains('shj') || sb.contains('fzc') || sb.contains('sharjah');
    final isShjCustomer =
        cb.contains('shj') || cb.contains('fzc') || cb.contains('sharjah');
    if (isShjSelected && isShjCustomer) return true;

    return false;
  }

  Future<void> fetchAllCustomers() async {
    try {
      final res = await _customerService.getCustomers();
      if (res.success && res.data != null) {
        // Database is the source of truth, including when it is empty.
        allCustomers.assignAll(res.data!);
        _applyLocalFilter();
      }
    } catch (_) {
      // Keep current list
    }
  }

  void _applyLocalFilter() {
    final query = searchQuery.value.trim().toLowerCase();
    final selectedBranch = Get.isRegistered<AuthController>()
        ? AuthController.to.selectedBranch.value
        : 'All';

    final filtered = allCustomers.where((c) {
      final matchesQuery =
          query.isEmpty ||
          c.name.toLowerCase().contains(query) ||
          (c.companyName?.toLowerCase().contains(query) ?? false) ||
          c.phone.contains(query) ||
          c.email.toLowerCase().contains(query);

      final matchesBranch = isBranchMatch(c.branch, selectedBranch);
      return matchesQuery && matchesBranch;
    }).toList();

    customers.assignAll(filtered);
  }

  Future<void> fetchCustomers() async {
    if (allCustomers.isEmpty) {
      isLoading.value = true;
    }
    try {
      await fetchAllCustomers();
      _applyLocalFilter();
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> selectCustomer(String id) async {
    final existing =
        allCustomers.firstWhereOrNull((c) => c.id == id) ??
        customers.firstWhereOrNull((c) => c.id == id);
    if (existing != null) {
      selectedCustomer.value = existing;
    } else {
      isLoading.value = true;
    }
    try {
      final res = await _customerService.getCustomerById(id);
      if (res.success && res.data != null) {
        selectedCustomer.value = res.data;
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<bool> createCustomer(Map<String, dynamic> payload) async {
    final res = await _customerService.createCustomer(payload);
    if (res.success && res.data != null) {
      allCustomers.insert(0, res.data!);
      customers.insert(0, res.data!);
      Get.back();
      Get.snackbar('Success', 'Customer created successfully');
      return true;
    } else {
      Get.snackbar('Error', res.message ?? 'Failed to create customer');
      return false;
    }
  }

  Future<bool> updateCustomer(String id, Map<String, dynamic> payload) async {
    final res = await _customerService.updateCustomer(id, payload);
    if (res.success && res.data != null) {
      final updated = res.data!;
      final i = allCustomers.indexWhere((c) => c.id == id);
      if (i != -1) allCustomers[i] = updated;
      _applyLocalFilter();
      if (selectedCustomer.value?.id == id) selectedCustomer.value = updated;
      Get.snackbar('Success', 'Customer updated successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to update customer');
    return false;
  }
}
