import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../config/app_theme.dart';
import '../controllers/auth_controller.dart';
import '../utils/permission_utils.dart';

class BranchSelector extends StatelessWidget {
  const BranchSelector({super.key});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final user = AuthController.to.currentUser.value;
      final selectedBranch = AuthController.to.selectedBranch.value;
      final canChange = PermissionUtils.canChangeBranchFilter(user);
      final masterBranches = AuthController.to.branches
          .where((b) => b.isActive)
          .toList();

      if (AuthController.to.branches.isEmpty &&
          !AuthController.to.isLoadingBranches.value) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (AuthController.to.branches.isEmpty &&
              !AuthController.to.isLoadingBranches.value) {
            AuthController.to.fetchBranches();
          }
        });
      }
      // Build options list from Branch Master (with fallback to AppConfig if loading)
      final List<Map<String, String>> branchOptions = [];

      if (canChange) {
        branchOptions.add({'value': 'All', 'label': 'All Branches'});
        for (final b in masterBranches) {
          final sName = b.displayShortName;
          branchOptions.add({'value': sName, 'label': sName});
        }
      } else {
        // Restricted users only see the branches assigned to them.
        final assigned = (user?.branch ?? '')
            .split(',')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .toList();
        final seen = <String>{};
        for (final token in assigned) {
          final matched = masterBranches.firstWhereOrNull(
            (b) =>
                b.id == token ||
                b.shortName.equalsIgnoreCase(token) ||
                b.displayShortName.equalsIgnoreCase(token) ||
                b.code.equalsIgnoreCase(token) ||
                b.name.equalsIgnoreCase(token) ||
                b.city.equalsIgnoreCase(token),
          );
          final label = matched?.displayShortName ?? token;
          if (seen.add(label.toLowerCase())) {
            branchOptions.add({'value': label, 'label': label});
          }
        }
      }

      if (!canChange && branchOptions.length > 1) {
        branchOptions.insert(0, {
          'value': AuthController.allMyBranches,
          'label': AuthController.allMyBranches,
        });
      }

      if (branchOptions.isEmpty) return const SizedBox.shrink();

      // Determine valid selected value
      String validValue = branchOptions.first['value']!;
      if (selectedBranch == AuthController.allMyBranches &&
          branchOptions.any((o) => o['value'] == selectedBranch)) {
        validValue = selectedBranch;
      } else if (selectedBranch != 'All' || !canChange) {
        final directMatch = branchOptions.firstWhereOrNull(
          (opt) => opt['value']!.equalsIgnoreCase(selectedBranch),
        );
        if (directMatch != null) {
          validValue = directMatch['value']!;
        } else {
          // Check if selectedBranch matches any branch shortName, displayShortName, code, name, city or id
          final matched = masterBranches.firstWhereOrNull(
            (b) =>
                b.shortName.equalsIgnoreCase(selectedBranch) ||
                b.displayShortName.equalsIgnoreCase(selectedBranch) ||
                b.code.equalsIgnoreCase(selectedBranch) ||
                b.name.equalsIgnoreCase(selectedBranch) ||
                b.city.equalsIgnoreCase(selectedBranch) ||
                b.id == selectedBranch,
          );
          if (matched != null) {
            final targetVal = matched.displayShortName;
            if (branchOptions.any((opt) => opt['value'] == targetVal)) {
              validValue = targetVal;
            }
          }
        }
      }

      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        decoration: BoxDecoration(
          color: AppTheme.background,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: AppTheme.border),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: validValue,
            icon: const Icon(
              Icons.keyboard_arrow_down,
              size: 18,
              color: AppTheme.textSecondary,
            ),
            isDense: true,
            style: const TextStyle(
              color: AppTheme.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
            items: branchOptions.map((opt) {
              return DropdownMenuItem<String>(
                value: opt['value'],
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.storefront,
                      size: 14,
                      color: AppTheme.primaryTeal,
                    ),
                    const SizedBox(width: 6),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 240),
                      child: Text(
                        opt['label']!,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
            onChanged: (val) {
              if (val != null) {
                AuthController.to.selectedBranch.value = val;
              }
            },
          ),
        ),
      );
    });
  }
}

extension on String {
  bool equalsIgnoreCase(String other) => toLowerCase() == other.toLowerCase();
}
