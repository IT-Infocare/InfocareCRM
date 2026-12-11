import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/industry_model.dart';
import '../../../utils/validators.dart';

class IndustryFormDialog extends StatefulWidget {
  final IndustryModel? industry;
  const IndustryFormDialog({super.key, this.industry});

  @override
  State<IndustryFormDialog> createState() => _IndustryFormDialogState();
}

class _IndustryFormDialogState extends State<IndustryFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late bool _isActive;
  bool _saving = false;

  bool get _isEditing => widget.industry != null;

  @override
  void initState() {
    super.initState();
    _codeController = TextEditingController(text: widget.industry?.code ?? '');
    _nameController = TextEditingController(text: widget.industry?.name ?? '');
    _isActive = widget.industry?.isActive ?? true;
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    final code = _codeController.text.trim().toUpperCase();
    final duplicate = AuthController.to.industries.any(
      (i) => i.code.toUpperCase() == code && i.id != widget.industry?.id,
    );
    if (duplicate) {
      Get.snackbar('Duplicate code', 'Industry code "$code" already exists');
      return;
    }

    setState(() => _saving = true);
    final payload = {
      'code': code,
      'name': _nameController.text.trim(),
      'is_active': _isActive,
    };
    IndustryModel? result;
    if (_isEditing) {
      final ok = await Get.find<SettingsController>().updateIndustry(
        widget.industry!.id,
        payload,
        showSnackbar: false,
      );
      if (ok) result = widget.industry;
    } else {
      // Works outside Settings too (normal users add industries from the lead/customer forms).
      // Pop the dialog before showing the snackbar so Get.snackbar's route doesn't collide with Navigator.pop.
      result = await AuthController.to.createIndustry(
        payload,
        showSnackbar: false,
      );
      if (result != null && Get.isRegistered<SettingsController>()) {
        Get.find<SettingsController>().industries.assignAll(
          AuthController.to.industries,
        );
      }
    }
    if (!mounted) return;
    setState(() => _saving = false);
    if (result != null) {
      Navigator.of(context).pop(result);
      Get.snackbar(
        'Success',
        _isEditing
            ? 'Industry updated successfully'
            : 'Industry created successfully',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 440,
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
                  Text(
                    _isEditing ? 'Edit Industry' : 'Add Industry',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => Get.back(),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Industry Code *',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _codeController,
                textCapitalization: TextCapitalization.characters,
                decoration: const InputDecoration(hintText: 'e.g. HOSP'),
                validator: (v) =>
                    Validators.required(v, message: 'Code is required'),
              ),
              const SizedBox(height: 14),
              const Text(
                'Industry Name *',
                style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(hintText: 'e.g. Hospitality'),
                validator: (v) =>
                    Validators.required(v, message: 'Name is required'),
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Active',
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                ),
                value: _isActive,
                onChanged: (v) => setState(() => _isActive = v),
              ),
              const SizedBox(height: 16),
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
                    child: Text(
                      _isEditing ? 'Update Industry' : 'Save Industry',
                    ),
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
