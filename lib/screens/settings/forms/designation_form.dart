import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../controllers/auth_controller.dart';
import '../../../models/designation_model.dart';
import '../../../utils/validators.dart';

class DesignationFormDialog extends StatefulWidget {
  const DesignationFormDialog({super.key});

  @override
  State<DesignationFormDialog> createState() => _DesignationFormDialogState();
}

class _DesignationFormDialogState extends State<DesignationFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final name = _nameController.text.trim();
    final existing = AuthController.to.designations
        .where((d) => d.name.toLowerCase() == name.toLowerCase())
        .toList();
    if (existing.isNotEmpty) {
      // Already in the master: just select it.
      Navigator.of(context).pop(existing.first);
      return;
    }
    setState(() => _saving = true);
    final DesignationModel? result = await AuthController.to.createDesignation({
      'name': name,
      'is_active': true,
    }, showSnackbar: false);
    if (!mounted) return;
    setState(() => _saving = false);
    if (result != null) {
      Navigator.of(context).pop(result);
      Get.snackbar('Success', 'Designation created successfully');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 400,
        padding: const EdgeInsets.all(28),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Add Designation',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Designation Name *',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                autofocus: true,
                decoration: const InputDecoration(
                  hintText: 'e.g. Procurement Manager',
                ),
                validator: (v) =>
                    Validators.required(v, message: 'Name is required'),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton(
                    onPressed: () => Get.back(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _saving ? null : _submit,
                    child: const Text('Save Designation'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
