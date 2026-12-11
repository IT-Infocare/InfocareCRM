import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../config/app_constants.dart';
import '../../config/app_routes.dart';
import '../../config/app_theme.dart';
import '../../controllers/auth_controller.dart';
import '../../controllers/lead_controller.dart';
import '../../utils/currency_utils.dart';
import '../../utils/date_utils.dart';
import '../../utils/permission_utils.dart';
import '../../models/lead_model.dart';
import '../../widgets/app_header.dart';
import '../../widgets/app_search_bar.dart';
import '../../widgets/app_sidebar.dart';
import '../../widgets/data_table_shell.dart';
import '../../widgets/filter_chip_bar.dart';
import '../../widgets/source_badge.dart';
import '../../widgets/stage_badge.dart';
import 'forms/lead_form.dart';

class LeadListScreen extends StatefulWidget {
  const LeadListScreen({super.key});

  @override
  State<LeadListScreen> createState() => _LeadListScreenState();
}

class _LeadListScreenState extends State<LeadListScreen> {
  late final LeadController _controller;

  @override
  void initState() {
    super.initState();
    _controller = Get.isRegistered<LeadController>()
        ? Get.find<LeadController>()
        : Get.put(LeadController());
    _controller.fetchLeads();
  }

  void _confirmDelete(LeadModel lead) {
    Get.dialog(
      AlertDialog(
        title: const Text('Delete Lead'),
        content: Text(
          'Delete the lead "${lead.contactName}"? This cannot be undone.',
        ),
        actions: [
          TextButton(onPressed: () => Get.back(), child: const Text('Cancel')),
          TextButton(
            onPressed: () async {
              Get.back();
              await _controller.deleteLead(lead.id);
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      body: Row(
        children: [
          const AppSidebar(currentRoute: AppRoutes.leads),
          Expanded(
            child: Column(
              children: [
                AppHeader(
                  title: 'Lead Inbox',
                  actions: [
                    ElevatedButton.icon(
                      onPressed: () {
                        Get.dialog(const LeadFormDialog());
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('New Lead'),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Search & Filter Toolbar
                        Row(
                          children: [
                            AppSearchBar(
                              hintText:
                                  'Search leads by name, company, requirement...',
                              onChanged: (val) {
                                controller.searchQuery.value = val;
                                controller.fetchLeads(page: 1);
                              },
                            ),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Obx(() {
                                return FilterChipBar(
                                  options: ['All', ...AppConstants.leadSources],
                                  selectedOption:
                                      controller.selectedSource.value,
                                  onSelected: (val) {
                                    controller.selectedSource.value = val;
                                    controller.fetchLeads(page: 1);
                                  },
                                );
                              }),
                            ),
                            OutlinedButton.icon(
                              onPressed: () {
                                Get.snackbar(
                                  'Export CSV',
                                  'CSV export triggered via backend API',
                                );
                              },
                              icon: const Icon(Icons.download, size: 16),
                              label: const Text('Export'),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Table
                        Expanded(
                          child: Obx(() {
                            final user = Get.isRegistered<AuthController>()
                                ? AuthController.to.currentUser.value
                                : null;
                            final canEdit =
                                PermissionUtils.canEditRecords(user) &&
                                user != null;
                            final rows = controller.leads.map((lead) {
                              final canDelete = PermissionUtils.canDeleteLead(
                                user,
                                lead,
                              );
                              return DataRow(
                                onSelectChanged: (_) {
                                  Get.toNamed(
                                    AppRoutes.leadDetailWithId(lead.id),
                                  );
                                },
                                cells: [
                                  DataCell(
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        if (lead.companyName != null &&
                                            lead.companyName!
                                                .trim()
                                                .isNotEmpty) ...[
                                          Text(
                                            lead.companyName!.trim(),
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                          Text(
                                            lead.contactName,
                                            style: const TextStyle(
                                              fontSize: 12,
                                              fontWeight: FontWeight.w400,
                                              color: AppTheme.textSecondary,
                                            ),
                                          ),
                                        ] else
                                          Text(
                                            lead.contactName,
                                            style: const TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.w700,
                                              color: AppTheme.textPrimary,
                                            ),
                                          ),
                                        if (lead.hasLocation) ...[
                                          const SizedBox(height: 3),
                                          Tooltip(
                                            message:
                                                'Click to open in Google Maps',
                                            child: InkWell(
                                              onTap: () =>
                                                  lead.openGoogleMaps(),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  const Icon(
                                                    Icons.location_on,
                                                    size: 12,
                                                    color: Color(0xFFEA4335),
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Flexible(
                                                    child: Text(
                                                      lead.displayLocation,
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: const TextStyle(
                                                        fontSize: 11,
                                                        color: AppTheme
                                                            .primaryTeal,
                                                        fontWeight:
                                                            FontWeight.w600,
                                                        decoration:
                                                            TextDecoration
                                                                .underline,
                                                      ),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    Text(
                                      AppDateUtils.formatFormDate(
                                        lead.createdAt,
                                      ),
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: AppTheme.textPrimary,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    SizedBox(
                                      width: 240,
                                      child: Text(
                                        lead.requirement,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontSize: 12),
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Obx(() {
                                      final ind = AuthController.to
                                          .industryName(lead.industryId);
                                      return Text(
                                        ind.isEmpty ? '-' : ind,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 13,
                                          color: ind.isEmpty
                                              ? Colors.grey.shade500
                                              : null,
                                        ),
                                      );
                                    }),
                                  ),
                                  DataCell(SourceBadge(source: lead.source)),
                                  DataCell(Text(lead.branch)),
                                  DataCell(
                                    Text(lead.ownerName ?? 'Unassigned'),
                                  ),
                                  DataCell(StageBadge(stage: lead.stage)),
                                  DataCell(
                                    Text(
                                      lead.nextFollowUpAt == null
                                          ? '-'
                                          : '${AppDateUtils.formatDateTime(lead.nextFollowUpAt, format: 'dd.MM.yyyy, hh:mm a')}${(lead.nextFollowUpType ?? '').isNotEmpty ? ' (${lead.nextFollowUpType})' : ''}',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color:
                                            AppDateUtils.isOverdue(
                                              lead.nextFollowUpAt,
                                            )
                                            ? Colors.redAccent
                                            : null,
                                      ),
                                    ),
                                  ),
                                  DataCell(
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisAlignment:
                                          MainAxisAlignment.center,
                                      children: [
                                        Text(
                                          AppDateUtils.calculateAge(
                                            lead.createdAt,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Text(
                                          CurrencyUtils.formatCompact(
                                            lead.estimatedValue,
                                          ),
                                          style: const TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.primaryTeal,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  DataCell(
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        if (canEdit)
                                          IconButton(
                                            tooltip: 'Edit lead',
                                            icon: const Icon(
                                              Icons.edit_outlined,
                                              size: 18,
                                            ),
                                            onPressed: () => Get.dialog(
                                              LeadFormDialog(lead: lead),
                                            ),
                                          ),
                                        if (canDelete)
                                          IconButton(
                                            tooltip: 'Delete lead',
                                            icon: const Icon(
                                              Icons.delete_outline,
                                              size: 18,
                                              color: AppTheme.danger,
                                            ),
                                            onPressed: () =>
                                                _confirmDelete(lead),
                                          ),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            }).toList();

                            return DataTableShell(
                              isLoading: controller.isLoading.value,
                              pagination: controller.pagination.value,
                              onPageChanged: (page) =>
                                  controller.fetchLeads(page: page),
                              columns: const [
                                DataColumn(label: Text('COMPANY / LEAD')),
                                DataColumn(label: Text('CREATED DATE')),
                                DataColumn(label: Text('REQUIREMENT')),
                                DataColumn(label: Text('INDUSTRY')),
                                DataColumn(label: Text('SOURCE')),
                                DataColumn(label: Text('BRANCH')),
                                DataColumn(label: Text('OWNER')),
                                DataColumn(label: Text('STAGE')),
                                DataColumn(label: Text('NEXT FOLLOW-UP')),
                                DataColumn(label: Text('AGE / VALUE')),
                                DataColumn(label: Text('ACTIONS')),
                              ],
                              rows: rows,
                            );
                          }),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
