import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../models/activity_model.dart';
import '../models/api_response.dart';
import '../models/lead_model.dart';
import '../models/deal_model.dart';
import '../models/pagination_model.dart';
import '../services/api_service.dart';
import '../services/customer_service.dart';
import '../services/lead_service.dart';
import '../utils/date_utils.dart';
import '../utils/lead_stage_utils.dart';
import '../utils/permission_utils.dart';
import 'auth_controller.dart';
import 'follow_up_controller.dart';
import 'pipeline_controller.dart';

class LeadController extends GetxController {
  final LeadService _leadService = LeadService(Get.find<ApiService>());

  final RxBool isLoading = true.obs;
  final RxBool isCreatingLead = false.obs;
  final RxList<LeadModel> leads = <LeadModel>[].obs;
  final Rxn<LeadModel> selectedLead = Rxn<LeadModel>();
  final RxList<ActivityModel> leadActivities = <ActivityModel>[].obs;
  final Rxn<PaginationModel> pagination = Rxn<PaginationModel>();

  // Filter & Search state
  final RxString searchQuery = ''.obs;
  final RxString selectedSource = 'All'.obs;
  final RxString selectedStatus = 'All'.obs;
  final RxInt currentPage = 1.obs;

  // AI Assistant state
  final RxBool isRewriting = false.obs;
  final RxString selectedTone = 'Professional'.obs;

  @override
  void onInit() {
    super.onInit();
    fetchLeads();
    if (Get.isRegistered<AuthController>()) {
      ever(AuthController.to.selectedBranch, (_) => fetchLeads(page: 1));
    }
  }

  Future<void> fetchLeads({int page = 1}) async {
    if (leads.isEmpty) {
      isLoading.value = true;
    }
    currentPage.value = page;
    try {
      final selectedBranch = Get.isRegistered<AuthController>()
          ? AuthController.to.selectedBranch.value
          : 'All';
      final filter = Get.isRegistered<AuthController>()
          ? AuthController.to.resolveBranchFilter(selectedBranch)
          : null;
      Future<ApiResponse<List<LeadModel>>> run(String? b) =>
          _leadService.getLeads(
            search: searchQuery.value.isNotEmpty ? searchQuery.value : null,
            branch: b,
            source: selectedSource.value != 'All' ? selectedSource.value : null,
            status: selectedStatus.value != 'All' ? selectedStatus.value : null,
            page: page,
          );
      final res = Get.isRegistered<AuthController>()
          ? await AuthController.to.fetchMerged<LeadModel>(
              filter,
              run,
              (l) => l.id,
            )
          : await run(filter);
      if (res.success && res.data != null) {
        leads.assignAll(res.data!);
        pagination.value = res.pagination;
      } else if (!res.success && res.message != null) {
        debugPrint('[LeadController] fetchLeads failed: ${res.message}');
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> selectLead(String id) async {
    final existing = leads.firstWhereOrNull((l) => l.id == id);
    if (existing != null) {
      selectedLead.value = existing;
    } else {
      isLoading.value = true;
    }
    try {
      final res = await _leadService.getLeadById(id);
      if (res.success && res.data != null) {
        selectedLead.value = res.data;
        fetchActivities(id);
      }
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> fetchActivities(String leadId) async {
    final res = await _leadService.getActivities(leadId);
    if (res.success && res.data != null) {
      leadActivities.assignAll(res.data!);
    }
  }

  final CustomerService _customerService = CustomerService(
    Get.find<ApiService>(),
  );

  Future<bool> createLead(
    Map<String, dynamic> payload, {
    bool createCustomer = true,
  }) async {
    if (isCreatingLead.value) return false;
    isCreatingLead.value = true;
    try {
      final finalPayload = Map<String, dynamic>.from(payload);

    // Create Customer in customers table first if createCustomer is true
    if (createCustomer || finalPayload['create_customer'] == true) {
      final custRes = await _customerService.createCustomer({
        'name': payload['contact_name'] ?? 'New Customer',
        'company_name': payload['company_name'],
        'email': payload['email'] ?? '',
        'phone': payload['phone'] ?? '',
        'branch': payload['branch'] ?? 'Dubai',
        'industry_id': payload['industry_id'],
        'designation': payload['designation'],
        'contact_name_2': payload['contact_name_2'],
        'contact_number_2': payload['contact_number_2'],
        'designation_2': payload['designation_2'],
      });
      if (custRes.success && custRes.data != null) {
        finalPayload['customer_id'] = custRes.data!.id;
        finalPayload['company_id'] = custRes.data!.id;
      }
      finalPayload.remove('create_customer');
    }

    final res = await _leadService.createLead(finalPayload);
    if (res.success && res.data != null) {
      final created = res.data!;
      // Clear any active search/source/status filter that would hide the new lead.
      if (searchQuery.value.isNotEmpty) searchQuery.value = '';
      if (selectedSource.value != 'All' &&
          selectedSource.value.toLowerCase() != created.source.toLowerCase()) {
        selectedSource.value = 'All';
      }
      if (selectedStatus.value != 'All' &&
          selectedStatus.value.toLowerCase() != created.status.toLowerCase()) {
        selectedStatus.value = 'All';
      }

      // If a privileged user created a lead under a different branch than the
      // active header filter, switch the filter so the new lead is visible.
      bool switchedBranch = false;
      if (Get.isRegistered<AuthController>()) {
        final auth = AuthController.to;
        final curBranch = auth.selectedBranch.value;
        if (curBranch != 'All' &&
            curBranch != AuthController.allMyBranches &&
            curBranch.toLowerCase() != created.branch.toLowerCase() &&
            PermissionUtils.canChangeBranchFilter(auth.currentUser.value)) {
          auth.selectedBranch.value = created.branch;
          switchedBranch = true;
        }
      }

      leads.insert(0, created);
      Get.back();
      if (!switchedBranch) {
        await fetchLeads(page: 1);
      }
      Get.snackbar('Success', 'Lead & Customer created successfully');
      return true;
    } else {
      Get.snackbar('Error', res.message ?? 'Failed to create lead');
      return false;
    }
    } finally {
      isCreatingLead.value = false;
    }
  }

  Future<bool> updateLead(String id, Map<String, dynamic> payload) async {
    final res = await _leadService.updateLead(id, payload);
    if (res.success && res.data != null) {
      final updated = res.data!;
      if (selectedLead.value?.id == id) {
        selectedLead.value = updated;
      }
      final idx = leads.indexWhere((l) => l.id == id);
      if (idx != -1) {
        leads[idx] = updated;
      }
      Get.snackbar(
        'Success',
        'Lead details updated successfully',
        backgroundColor: const Color(0xFF0F766E),
        colorText: Colors.white,
      );
      return true;
    } else {
      Get.snackbar('Error', res.message ?? 'Failed to update lead');
      return false;
    }
  }

  Future<bool> updateLeadStage(
    String leadId,
    String newStage, {
    String? lostReason,
  }) async {
    final derivedStatus = LeadStageUtils.deriveStatusFromStage(newStage);
    final idx = leads.indexWhere((l) => l.id == leadId);
    LeadModel? oldLead;
    if (idx != -1) {
      oldLead = leads[idx];
      leads[idx] = oldLead.copyWith(stage: newStage, status: derivedStatus);
    }
    if (selectedLead.value?.id == leadId) {
      selectedLead.value = selectedLead.value!.copyWith(
        stage: newStage,
        status: derivedStatus,
      );
    }

    // Synchronize PipelineController if registered
    DealModel? oldDeal;
    int dealIdx = -1;
    final pipeCtrl = Get.isRegistered<PipelineController>()
        ? Get.find<PipelineController>()
        : null;
    if (pipeCtrl != null) {
      dealIdx = pipeCtrl.deals.indexWhere(
        (d) => d.id == leadId || d.leadId == leadId,
      );
      if (dealIdx != -1) {
        oldDeal = pipeCtrl.deals[dealIdx];
        pipeCtrl.deals[dealIdx] = oldDeal.copyWith(
          stage: newStage,
          lostReason: lostReason,
        );
      }
    }

    final res = await _leadService.updateLead(leadId, {
      'stage': newStage,
      'status': derivedStatus,
      if (lostReason != null) 'lost_reason': lostReason,
    });

    if (!res.success) {
      if (idx != -1 && oldLead != null) leads[idx] = oldLead;
      if (selectedLead.value?.id == leadId && oldLead != null) {
        selectedLead.value = oldLead;
      }
      if (pipeCtrl != null && dealIdx != -1 && oldDeal != null) {
        pipeCtrl.deals[dealIdx] = oldDeal;
      }
      Get.snackbar('Error', res.message ?? 'Failed to update stage');
      return false;
    }

    Get.snackbar(
      'Stage Updated',
      'Moved to ${LeadStageUtils.getLabel(newStage)}',
      backgroundColor: const Color(0xFF0F766E),
      colorText: Colors.white,
    );
    return true;
  }

  String? _currentUserDisplayName() {
    if (!Get.isRegistered<AuthController>()) return null;
    final u = AuthController.to.currentUser.value;
    if (u == null) return null;
    if (u.name.trim().isNotEmpty) return u.name.trim();
    if (u.username.trim().isNotEmpty) return u.username.trim();
    return null;
  }

  void _refreshFollowUpControllers() {
    if (Get.isRegistered<FollowUpController>(
      tag: FollowUpController.dashboardTag,
    )) {
      Get.find<FollowUpController>(tag: FollowUpController.dashboardTag).load();
    }
    if (Get.isRegistered<FollowUpController>()) {
      Get.find<FollowUpController>().load();
    }
  }

  Future<bool> addActivity(
    String leadId,
    String type,
    String description, {
    bool isCompleted = false,
  }) async {
    final res = await _leadService.addActivity(
      leadId,
      type,
      description,
      isCompleted: isCompleted,
      createdBy: _currentUserDisplayName(),
    );
    if (res.success && res.data != null) {
      leadActivities.insert(0, res.data!);
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to log activity');
    return false;
  }

  Future<bool> updateActivity(
    String leadId,
    String activityId,
    String type,
    String description, {
    bool? isCompleted,
    bool showSnackbar = true,
  }) async {
    final res = await _leadService.updateActivity(
      leadId,
      activityId,
      type: type,
      description: description,
      isCompleted: isCompleted,
      createdBy: _currentUserDisplayName(),
    );
    if (res.success) {
      final idx = leadActivities.indexWhere((a) => a.id == activityId);
      if (idx != -1) {
        leadActivities[idx] =
            res.data ??
            leadActivities[idx].copyWith(
              type: type,
              description: description,
              isCompleted: isCompleted,
              completedAt: isCompleted == true ? DateTime.now() : null,
              clearCompletedAt: isCompleted == false,
            );
      } else if (res.data != null) {
        leadActivities.insert(0, res.data!);
      }
      if (showSnackbar) {
        Get.snackbar(
          'Success',
          isCompleted == true
              ? 'Activity marked as completed'
              : (isCompleted == false
                    ? 'Activity marked as pending'
                    : 'Activity updated successfully'),
          backgroundColor: const Color(0xFF0F766E),
          colorText: Colors.white,
        );
      }
      return true;
    } else {
      Get.snackbar('Error', res.message ?? 'Failed to update activity');
      return false;
    }
  }

  Future<bool> toggleActivityCompleted(
    String leadId,
    ActivityModel activity,
  ) {
    return updateActivity(
      leadId,
      activity.id,
      activity.type,
      activity.description,
      isCompleted: !activity.isCompleted,
    );
  }

  /// Marks the lead's current follow-up as completed (logging a completed activity)
  /// and optionally schedules the next follow-up date, time, and type.
  Future<bool> completeLeadFollowUp(
    LeadModel lead, {
    String? notes,
    DateTime? nextFollowUpAt,
    String? nextFollowUpType,
    bool showSnackbar = true,
  }) async {
    final prevType = (lead.nextFollowUpType ?? 'call').trim().toLowerCase();
    final activityType = prevType == 'visit' ? 'visit' : 'call';
    final scheduledText = lead.nextFollowUpAt != null
        ? ' (${AppDateUtils.formatFormDateTime(lead.nextFollowUpAt)})'
        : '';
    final cleanNotes = (notes ?? '').trim();
    final summary =
        'Completed ${activityType == 'visit' ? 'Visit' : 'Call'} follow-up$scheduledText${cleanNotes.isNotEmpty ? ' — $cleanNotes' : ''}';

    final actRes = await _leadService.addActivity(
      lead.id,
      activityType,
      summary,
      isCompleted: true,
      createdBy: _currentUserDisplayName(),
    );
    if (actRes.success && actRes.data != null) {
      leadActivities.insert(0, actRes.data!);
    }

    final payload = <String, dynamic>{
      'next_follow_up_at': nextFollowUpAt?.toUtc().toIso8601String(),
      'next_follow_up_type': nextFollowUpAt != null
          ? (nextFollowUpType ?? 'call')
          : null,
    };

    final res = await _leadService.updateLead(lead.id, payload);
    if (res.success && res.data != null) {
      final updated = res.data!;
      if (selectedLead.value?.id == lead.id) {
        selectedLead.value = updated;
      }
      final idx = leads.indexWhere((l) => l.id == lead.id);
      if (idx != -1) leads[idx] = updated;
      _refreshFollowUpControllers();
      if (showSnackbar) {
        Get.snackbar(
          'Follow-up Completed',
          nextFollowUpAt != null
              ? 'Marked completed & next follow-up scheduled for ${AppDateUtils.formatFormDateTime(nextFollowUpAt)}'
              : 'Follow-up marked as completed',
          backgroundColor: const Color(0xFF0F766E),
          colorText: Colors.white,
        );
      }
      return true;
    }

    if (showSnackbar) {
      Get.snackbar('Error', res.message ?? 'Failed to complete follow-up');
    }
    return false;
  }

  /// Schedules or reschedules the lead's next follow-up date, time, and type.
  Future<bool> scheduleLeadFollowUp(
    LeadModel lead, {
    required DateTime nextFollowUpAt,
    required String nextFollowUpType,
    bool isReschedule = false,
    String? notes,
    bool showSnackbar = true,
  }) async {
    final res = await _leadService.updateLead(lead.id, {
      'next_follow_up_at': nextFollowUpAt.toUtc().toIso8601String(),
      'next_follow_up_type': nextFollowUpType,
    });
    if (res.success && res.data != null) {
      final updated = res.data!;
      if (selectedLead.value?.id == lead.id) {
        selectedLead.value = updated;
      }
      final idx = leads.indexWhere((l) => l.id == lead.id);
      if (idx != -1) leads[idx] = updated;
      _refreshFollowUpControllers();

      if (isReschedule) {
        final activityType = nextFollowUpType.toLowerCase() == 'visit'
            ? 'visit'
            : 'call';
        final fromText = lead.nextFollowUpAt != null
            ? ' from ${AppDateUtils.formatFormDateTime(lead.nextFollowUpAt)}'
            : '';
        final toText = AppDateUtils.formatFormDateTime(nextFollowUpAt);
        final cleanNotes = (notes ?? '').trim();
        final summary =
            'Rescheduled ${activityType == 'visit' ? 'Visit' : 'Call'} follow-up$fromText to $toText${cleanNotes.isNotEmpty ? ' — $cleanNotes' : ''}';
        final actRes = await _leadService.addActivity(
          lead.id,
          activityType,
          summary,
          isCompleted: false,
          createdBy: _currentUserDisplayName(),
        );
        if (actRes.success && actRes.data != null) {
          leadActivities.insert(0, actRes.data!);
        }
      }

      if (showSnackbar) {
        Get.snackbar(
          isReschedule ? 'Follow-up Rescheduled' : 'Follow-up Scheduled',
          'Next follow-up set for ${AppDateUtils.formatFormDateTime(nextFollowUpAt)}',
          backgroundColor: const Color(0xFF0F766E),
          colorText: Colors.white,
        );
      }
      return true;
    }
    if (showSnackbar) {
      Get.snackbar('Error', res.message ?? 'Failed to schedule follow-up');
    }
    return false;
  }

  /// Marks the lead's current follow-up as NOT completed (logging an activity),
  /// and optionally reschedules a new follow-up or clears the current one.
  Future<bool> markLeadFollowUpNotCompleted(
    LeadModel lead, {
    String? reason,
    DateTime? nextFollowUpAt,
    String? nextFollowUpType,
    bool showSnackbar = true,
  }) async {
    final prevType = (lead.nextFollowUpType ?? 'call').trim().toLowerCase();
    final activityType = prevType == 'visit' ? 'visit' : 'call';
    final scheduledText = lead.nextFollowUpAt != null
        ? ' (${AppDateUtils.formatFormDateTime(lead.nextFollowUpAt)})'
        : '';
    final cleanReason = (reason ?? '').trim();
    final summary =
        'Follow-up not completed (${activityType == 'visit' ? 'Visit' : 'Call'}$scheduledText)${cleanReason.isNotEmpty ? ' — $cleanReason' : ''}';

    final actRes = await _leadService.addActivity(
      lead.id,
      activityType,
      summary,
      isCompleted: false,
      createdBy: _currentUserDisplayName(),
    );
    if (actRes.success && actRes.data != null) {
      leadActivities.insert(0, actRes.data!);
    }

    final payload = <String, dynamic>{
      'next_follow_up_at': nextFollowUpAt?.toUtc().toIso8601String(),
      'next_follow_up_type': nextFollowUpAt != null
          ? (nextFollowUpType ?? 'call')
          : null,
    };

    final res = await _leadService.updateLead(lead.id, payload);
    if (res.success && res.data != null) {
      final updated = res.data!;
      if (selectedLead.value?.id == lead.id) {
        selectedLead.value = updated;
      }
      final idx = leads.indexWhere((l) => l.id == lead.id);
      if (idx != -1) leads[idx] = updated;
      _refreshFollowUpControllers();
      if (showSnackbar) {
        Get.snackbar(
          'Follow-up Updated',
          nextFollowUpAt != null
              ? 'Marked not completed & rescheduled for ${AppDateUtils.formatFormDateTime(nextFollowUpAt)}'
              : 'Follow-up marked as not completed',
          backgroundColor: const Color(0xFFD97706),
          colorText: Colors.white,
        );
      }
      return true;
    }
    if (showSnackbar) {
      Get.snackbar('Error', res.message ?? 'Failed to update follow-up');
    }
    return false;
  }

  /// Cancels the lead's scheduled follow-up (clears it and logs cancellation activity).
  Future<bool> cancelLeadFollowUp(
    LeadModel lead, {
    String? reason,
    bool showSnackbar = true,
  }) async {
    final prevType = (lead.nextFollowUpType ?? 'call').trim().toLowerCase();
    final activityType = prevType == 'visit' ? 'visit' : 'call';
    final scheduledText = lead.nextFollowUpAt != null
        ? ' (${AppDateUtils.formatFormDateTime(lead.nextFollowUpAt)})'
        : '';
    final cleanReason = (reason ?? '').trim();
    final summary =
        'Cancelled ${activityType == 'visit' ? 'Visit' : 'Call'} follow-up$scheduledText${cleanReason.isNotEmpty ? ' — $cleanReason' : ''}';

    final actRes = await _leadService.addActivity(
      lead.id,
      activityType,
      summary,
      isCompleted: false,
      createdBy: _currentUserDisplayName(),
    );
    if (actRes.success && actRes.data != null) {
      leadActivities.insert(0, actRes.data!);
    }

    final res = await _leadService.updateLead(lead.id, {
      'next_follow_up_at': null,
      'next_follow_up_type': null,
    });
    if (res.success && res.data != null) {
      final updated = res.data!;
      if (selectedLead.value?.id == lead.id) {
        selectedLead.value = updated;
      }
      final idx = leads.indexWhere((l) => l.id == lead.id);
      if (idx != -1) leads[idx] = updated;
      _refreshFollowUpControllers();
      if (showSnackbar) {
        Get.snackbar(
          'Follow-up Cancelled',
          'Scheduled follow-up has been cancelled',
          backgroundColor: const Color(0xFFDC2626),
          colorText: Colors.white,
        );
      }
      return true;
    }
    if (showSnackbar) {
      Get.snackbar('Error', res.message ?? 'Failed to cancel follow-up');
    }
    return false;
  }

  Future<bool> deleteLead(String id) async {
    final res = await _leadService.deleteLead(id);
    if (res.success) {
      leads.removeWhere((l) => l.id == id);
      if (selectedLead.value?.id == id) selectedLead.value = null;
      Get.snackbar('Success', 'Lead deleted successfully');
      return true;
    }
    Get.snackbar('Error', res.message ?? 'Failed to delete lead');
    return false;
  }

  Future<bool> deleteActivity(String leadId, String activityId) async {
    final res = await _leadService.deleteActivity(leadId, activityId);
    if (res.success) {
      leadActivities.removeWhere((a) => a.id == activityId);
      Get.snackbar(
        'Success',
        'Activity deleted',
        backgroundColor: const Color(0xFF0F766E),
        colorText: Colors.white,
      );
      return true;
    } else {
      Get.snackbar('Error', res.message ?? 'Failed to delete activity');
      return false;
    }
  }

  final RxBool isSendingEmail = false.obs;

  /// Sends a real email through the API, in the current user's name (replies and CC go to them).
  Future<bool> sendEmailToLead(
    LeadModel lead,
    String content, {
    required String to,
    required String subject,
  }) async {
    isSendingEmail.value = true;
    try {
      final user = Get.isRegistered<AuthController>()
          ? AuthController.to.currentUser.value
          : null;
      final res = await _leadService.sendEmail(
        lead.id,
        to: to,
        subject: subject,
        body: content,
        senderName: user?.name ?? user?.username,
        senderEmail: user?.email,
      );
      if (res.success) {
        await addActivity(
          lead.id,
          'email',
          'Sent email to $to - Subject: "$subject"\n$content',
        );
        Get.snackbar(
          'Email Sent',
          'Message sent to $to',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF0F766E),
          colorText: const Color(0xFFFFFFFF),
          duration: const Duration(seconds: 4),
        );
        return true;
      }
      Get.snackbar(
        'Email not sent',
        res.message ?? 'The email could not be sent',
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        duration: const Duration(seconds: 6),
      );
      return false;
    } finally {
      isSendingEmail.value = false;
    }
  }

  Future<void> approveAiDraftReply() async {
    if (selectedLead.value == null) return;
    final l = selectedLead.value!;
    await sendEmailToLead(
      l,
      l.aiDraftReply ?? '',
      to: l.email,
      subject: 'Follow-up from Infocare',
    );
  }

  Future<String?> rewriteEmailWithClaude(
    String currentDraft, {
    String? tone,
    String? apiKey,
  }) async {
    final lead = selectedLead.value;
    if (lead == null) return null;
    isRewriting.value = true;
    try {
      final user = Get.isRegistered<AuthController>()
          ? AuthController.to.currentUser.value
          : null;
      final senderName = user?.name ?? user?.username ?? 'Account Manager';

      final res = await _leadService.rewriteEmail(
        draft: currentDraft,
        contactName: lead.contactName,
        companyName: lead.companyName,
        requirement: lead.requirement,
        senderName: senderName,
        tone: tone ?? selectedTone.value,
        apiKey: apiKey,
      );

      if (res.success && res.data != null && res.data!.isNotEmpty) {
        final rewritten = res.data!;
        selectedLead.value = lead.copyWith(aiDraftReply: rewritten);
        Get.snackbar(
          'Email Rewritten with Claude',
          'Your draft has been polished into a professional email',
          backgroundColor: const Color(0xFF0F766E),
          colorText: Colors.white,
          duration: const Duration(seconds: 3),
        );
        return rewritten;
      } else {
        Get.snackbar(
          'Notice',
          res.message ?? 'Could not rewrite draft at this time',
        );
        return null;
      }
    } finally {
      isRewriting.value = false;
    }
  }

  Future<void> rewriteAiDraftReply({String? draft}) async {
    if (selectedLead.value == null) return;
    final current = draft ?? selectedLead.value!.aiDraftReply ?? '';
    await rewriteEmailWithClaude(current);
  }
}
