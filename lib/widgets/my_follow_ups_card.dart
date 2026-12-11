import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../config/app_routes.dart';
import '../config/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../controllers/follow_up_controller.dart';
import '../models/follow_up_model.dart';
import '../utils/date_utils.dart';

/// Dashboard card showing the logged-in user's next follow-ups (leads + tasks)
/// with full details, date and time in ascending order (today at the top first).
class MyFollowUpsCard extends StatefulWidget {
  const MyFollowUpsCard({super.key});

  @override
  State<MyFollowUpsCard> createState() => _MyFollowUpsCardState();
}

class _MyFollowUpsCardState extends State<MyFollowUpsCard> {
  late final FollowUpController _c;

  @override
  void initState() {
    super.initState();
    _c = Get.isRegistered<FollowUpController>(tag: FollowUpController.dashboardTag)
        ? Get.find<FollowUpController>(tag: FollowUpController.dashboardTag)
        : Get.put(
            FollowUpController(initialMineOnly: true),
            tag: FollowUpController.dashboardTag,
          );
    // Refresh whenever the user navigates back to the Dashboard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _c.load();
    });
  }

  void _openItem(FollowUpItem item) {
    final leadId = item.targetLeadId;
    if (leadId != null && leadId.isNotEmpty) {
      Get.toNamed(AppRoutes.leadDetailWithId(leadId));
    } else {
      Get.toNamed(AppRoutes.tasks);
    }
  }

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppTheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppTheme.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Obx(() {
          final isLoading = _c.isLoading.value;
          final error = _c.errorMessage.value;
          final mineOnly = _c.mineOnly.value;
          final data = _c.data.value;
          final currentAndUpcoming = data.currentAndUpcoming;
          final overdue = data.overdueAscending;

          final user = Get.isRegistered<AuthController>()
              ? AuthController.to.currentUser.value
              : null;
          final canViewTeam =
              user != null &&
              (user.role == 'admin' || user.role == 'management');

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.event_available_outlined,
                        color: AppTheme.primaryTeal,
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            mineOnly
                                ? 'My Next Follow-ups'
                                : 'Team Next Follow-ups',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary,
                            ),
                          ),
                          const Text(
                            'Today first, sorted in ascending date & time order',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (canViewTeam) ...[
                        _scopeToggle(mineOnly),
                        const SizedBox(width: 8),
                      ],
                      TextButton(
                        onPressed: () => Get.toNamed(AppRoutes.calendar),
                        child: const Text('Calendar'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (isLoading && data.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 28),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (error.isNotEmpty && data.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          error,
                          style: const TextStyle(color: AppTheme.danger),
                        ),
                      ),
                      TextButton(onPressed: _c.load, child: const Text('Retry')),
                    ],
                  ),
                )
              else if (data.isEmpty)
                const Padding(
                  padding: EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'No follow-ups scheduled.',
                      style: TextStyle(color: AppTheme.textSecondary),
                    ),
                  ),
                )
              else ...[
                if (currentAndUpcoming.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No follow-ups scheduled for today or upcoming dates.',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: currentAndUpcoming.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (_, index) => _buildRow(
                      currentAndUpcoming[index],
                      isOverdue: false,
                      showOwner: !mineOnly,
                    ),
                  ),
                if (overdue.isNotEmpty) ...[
                  const Divider(height: 28),
                  Row(
                    children: [
                      const Icon(
                        Icons.warning_amber_rounded,
                        size: 16,
                        color: AppTheme.danger,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Overdue (${overdue.length})',
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: AppTheme.danger,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: overdue.length,
                    separatorBuilder: (_, __) => const Divider(height: 12),
                    itemBuilder: (_, index) => _buildRow(
                      overdue[index],
                      isOverdue: true,
                      showOwner: !mineOnly,
                    ),
                  ),
                ],
              ],
            ],
          );
        }),
      ),
    );
  }

  Widget _scopeToggle(bool mineOnly) {
    Widget chip(String label, bool active, VoidCallback onTap) {
      return InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(6),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: active ? AppTheme.primaryTeal : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: active ? Colors.white : AppTheme.textSecondary,
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: AppTheme.background,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          chip('Mine', mineOnly, () => _c.setMineOnly(true)),
          chip('All', !mineOnly, () => _c.setMineOnly(false)),
        ],
      ),
    );
  }

  Widget _buildRow(
    FollowUpItem item, {
    required bool isOverdue,
    required bool showOwner,
  }) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final tomorrow = today.add(const Duration(days: 1));
    final isToday = !isOverdue && _isSameDay(item.dueAt, today);
    final isTomorrow = !isOverdue && _isSameDay(item.dueAt, tomorrow);

    final Color accent = isOverdue
        ? AppTheme.danger
        : (isToday ? AppTheme.primaryTeal : AppTheme.info);

    final IconData icon = item.isTask
        ? Icons.task_alt
        : ((item.type ?? '').toLowerCase() == 'visit'
              ? Icons.place_outlined
              : Icons.phone_outlined);

    final contactParts = <String>[
      if (item.displayContact != null) item.displayContact!,
      if ((item.phone ?? '').trim().isNotEmpty) item.phone!.trim(),
    ];

    final detailParts = <String>[
      if ((item.requirement ?? '').trim().isNotEmpty) item.requirement!.trim(),
      if (showOwner && (item.ownerName ?? '').trim().isNotEmpty)
        'Owner: ${item.ownerName!.trim()}',
    ];

    String? dayBadge;
    if (isOverdue) {
      dayBadge = 'OVERDUE';
    } else if (isToday) {
      dayBadge = 'TODAY';
    } else if (isTomorrow) {
      dayBadge = 'TOMORROW';
    }

    return InkWell(
      onTap: () => _openItem(item),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: accent.withValues(alpha: 0.12),
              child: Icon(icon, color: accent, size: 18),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          item.displayHeading,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.typeLabel.toUpperCase(),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (contactParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      contactParts.join(' • '),
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                  if (detailParts.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      detailParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                if (dayBadge != null) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      dayBadge,
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(
                  AppDateUtils.formatFormDate(item.dueAt),
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: isOverdue ? AppTheme.danger : AppTheme.textPrimary,
                  ),
                ),
                Text(
                  AppDateUtils.formatDateTime(item.dueAt, format: 'hh:mm a'),
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textSecondary,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
