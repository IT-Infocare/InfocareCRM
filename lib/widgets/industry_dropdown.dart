import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../models/industry_model.dart';
import '../screens/settings/forms/industry_form.dart';

/// Dropdown bound to the Industry master. [value] is the selected industry id
/// (null = none). Inactive industries are hidden unless already selected.
class IndustryDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const IndustryDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final auth = AuthController.to;
    if (auth.industries.isEmpty) auth.fetchIndustries();

    return Obx(() {
      final options = auth.industries
          .where((i) => i.isActive || i.id == value)
          .toList();
      final selected = options.any((i) => i.id == value) ? value : null;
      final dropdown = DropdownButtonFormField<String?>(
        key: ValueKey(selected),
        initialValue: selected,
        isExpanded: true,
        decoration: const InputDecoration(hintText: 'Select industry'),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('— None —')),
          ...options.map(
            (i) => DropdownMenuItem<String?>(
              value: i.id,
              child: Text(i.label, overflow: TextOverflow.ellipsis),
            ),
          ),
        ],
        onChanged: onChanged,
      );
      return Row(
        children: [
          Expanded(child: dropdown),
          const SizedBox(width: 6),
          IconButton(
            tooltip: 'Add new industry',
            icon: const Icon(
              Icons.add_circle_outline,
              color: Color(0xFF0F766E),
            ),
            onPressed: () async {
              final created = await Get.dialog<IndustryModel>(
                const IndustryFormDialog(),
              );
              if (created != null) onChanged(created.id);
            },
          ),
        ],
      );
    });
  }
}
