import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../config/app_routes.dart';
import '../config/app_theme.dart';
import '../controllers/follow_up_controller.dart';

/// Dashboard strip showing the user's due-today / upcoming / overdue follow-up counts.
class FollowUpStrip extends StatelessWidget {
  const FollowUpStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final c =
        Get.isRegistered<FollowUpController>(
          tag: FollowUpController.dashboardTag,
        )
        ? Get.find<FollowUpController>(tag: FollowUpController.dashboardTag)
        : Get.put(
            FollowUpController(initialMineOnly: true),
            tag: FollowUpController.dashboardTag,
          );
    return Obx(() {
      if (c.isLoading.value && c.data.value.isEmpty) {
        return const SizedBox.shrink();
      }
      if (c.errorMessage.value.isNotEmpty && c.data.value.isEmpty) {
        return const SizedBox.shrink();
      }
      final d = c.data.value;
      return Container(
        margin: const EdgeInsets.only(bottom: 20),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppTheme.border),
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          runSpacing: 8,
          children: [
            const Icon(Icons.event_note_outlined, color: AppTheme.primaryTeal),
            Text(
              c.mineOnly.value ? 'My Follow-ups' : 'Team Follow-ups',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            _chip('${d.today.length} due today', AppTheme.primaryTeal),
            _chip('${d.upcoming.length} upcoming', AppTheme.textSecondary),
            _chip('${d.overdue.length} overdue', Colors.redAccent),
            TextButton(
              onPressed: () => Get.toNamed(AppRoutes.calendar),
              child: const Text('Open calendar'),
            ),
          ],
        ),
      );
    });
  }

  Widget _chip(String label, Color color) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: 0.12),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Text(
      label,
      style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
    ),
  );
}
