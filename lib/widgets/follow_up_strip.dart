import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../config/app_routes.dart';
import '../config/app_theme.dart';
import '../controllers/follow_up_controller.dart';

/// Dashboard strip showing overdue / due-today follow-up counts.
class FollowUpStrip extends StatelessWidget {
  const FollowUpStrip({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.put(FollowUpController());
    return Obx(() {
      if (c.isLoading.value) return const SizedBox.shrink();
      if (c.errorMessage.value.isNotEmpty) return const SizedBox.shrink();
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
            const Text(
              'Follow-ups',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            _chip('${d.overdue.length} overdue', Colors.redAccent),
            _chip('${d.today.length} due today', AppTheme.primaryTeal),
            _chip('${d.upcoming.length} upcoming', AppTheme.textSecondary),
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
