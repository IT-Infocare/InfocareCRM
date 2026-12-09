import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../controllers/auth_controller.dart';
import '../models/designation_model.dart';
import '../screens/settings/forms/designation_form.dart';

/// Dropdown bound to the Designation master. [value] is the designation NAME
/// (stored as text on leads/customers); null/empty = none.
class DesignationDropdown extends StatelessWidget {
  final String? value;
  final ValueChanged<String?> onChanged;

  const DesignationDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final auth = AuthController.to;
    if (auth.designations.isEmpty) auth.fetchDesignations();

    return Obx(() {
      final current = (value ?? '').trim();
      final names = auth.designations
          .where((d) => d.isActive || d.name == current)
          .map((d) => d.name)
          .toList();
      // Keep legacy free-text values selectable.
      if (current.isNotEmpty && !names.contains(current)) names.add(current);
      final dropdown = DropdownButtonFormField<String?>(
        key: ValueKey(current),
        initialValue: current.isEmpty ? null : current,
        isExpanded: true,
        decoration: const InputDecoration(hintText: 'Select designation'),
        items: [
          const DropdownMenuItem<String?>(value: null, child: Text('— None —')),
          ...names.map(
            (n) => DropdownMenuItem<String?>(
              value: n,
              child: Text(n, overflow: TextOverflow.ellipsis),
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
            tooltip: 'Add new designation',
            icon: const Icon(
              Icons.add_circle_outline,
              color: Color(0xFF0F766E),
            ),
            onPressed: () async {
              final created = await Get.dialog<DesignationModel>(
                const DesignationFormDialog(),
              );
              if (created != null) onChanged(created.name);
            },
          ),
        ],
      );
    });
  }
}
