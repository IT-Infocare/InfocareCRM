import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/customer_controller.dart';
import '../../../models/customer_model.dart';
import '../../../utils/google_maps_utils.dart';
import '../../../utils/validators.dart';
import '../../../widgets/google_maps_picker_dialog.dart';
import '../../../widgets/industry_dropdown.dart';

class CustomerFormDialog extends StatefulWidget {
  final CustomerModel? customer;
  const CustomerFormDialog({super.key, this.customer});

  @override
  State<CustomerFormDialog> createState() => _CustomerFormDialogState();
}

class _CustomerFormDialogState extends State<CustomerFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _companyController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _designationController = TextEditingController();
  final _contact2Controller = TextEditingController();
  final _contactName2Controller = TextEditingController();
  final _designation2Controller = TextEditingController();
  final _mobile2Controller = TextEditingController();
  final _remarksController = TextEditingController();

  String? _industryId;

  bool get _isEditing => widget.customer != null;

  @override
  void initState() {
    super.initState();
    final c = widget.customer;
    if (c != null) {
      _nameController.text = c.name;
      _companyController.text = c.companyName ?? '';
      _emailController.text = c.email;
      _phoneController.text = c.phone;
      _addressController.text = c.address ?? '';
      _designationController.text = c.designation ?? '';
      _contact2Controller.text = c.contactNumber2 ?? '';
      _contactName2Controller.text = c.contactName2 ?? '';
      _designation2Controller.text = c.designation2 ?? '';
      _mobile2Controller.text = c.mobileNumber2 ?? '';
      _remarksController.text = c.remarks ?? '';
      _industryId = c.industryId;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _designationController.dispose();
    _contact2Controller.dispose();
    _contactName2Controller.dispose();
    _designation2Controller.dispose();
    _mobile2Controller.dispose();
    _remarksController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_formKey.currentState!.validate()) {
      final user = Get.isRegistered<AuthController>()
          ? Get.find<AuthController>().currentUser.value
          : null;
      final payload = <String, dynamic>{
        'name': _nameController.text.trim(),
        'company_name': _companyController.text.trim().isNotEmpty
            ? _companyController.text.trim()
            : null,
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'address': _addressController.text.trim(),
        'designation': _designationController.text.trim(),
        'contact_number_2': _contact2Controller.text.trim(),
        'contact_name_2': _contactName2Controller.text.trim(),
        'designation_2': _designation2Controller.text.trim(),
        'mobile_number_2': _mobile2Controller.text.trim(),
        'remarks': _remarksController.text.trim(),
        'industry_id': _industryId,
      };
      if (_isEditing) {
        final ok = await Get.find<CustomerController>().updateCustomer(
          widget.customer!.id,
          payload,
        );
        if (ok && mounted) Navigator.of(context).pop();
        return;
      }
      payload.addAll({
        'branch': Get.isRegistered<AuthController>()
            ? AuthController.to.defaultBranchForNewRecord
            : (user?.branch ?? ''),
        'emirate': 'Dubai',
        'owner_id': user?.id ?? 'a0000000-0000-4000-a000-000000000001',
        'owner_name': user?.name ?? user?.username ?? 'Admin',
      });
      Get.find<CustomerController>().createCustomer(payload);
    }
  }

  Widget _sectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Text(
      t.toUpperCase(),
      style: const TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Color(0xFF0F766E),
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController c, {
    String? Function(String?)? validator,
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
        ),
        const SizedBox(height: 6),
        TextFormField(controller: c, validator: validator, maxLines: maxLines),
      ],
    );
  }

  Widget _pair(Widget l, Widget r) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Expanded(child: l),
      const SizedBox(width: 12),
      Expanded(child: r),
    ],
  );

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Container(
        width: 520,
        padding: const EdgeInsets.all(28),
        child: SingleChildScrollView(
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
                      _isEditing
                          ? 'Edit Customer Account'
                          : 'Add Customer Account',
                      style: TextStyle(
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
                _sectionTitle('Company'),
                _pair(
                  _field('Company Name', _companyController),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Industry',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      const SizedBox(height: 6),
                      IndustryDropdown(
                        value: _industryId,
                        onChanged: (v) => setState(() => _industryId = v),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Office Address / Emirate',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        InkWell(
                          onTap: () async {
                            final picked =
                                await Get.dialog<SelectedMapLocation>(
                                  GoogleMapsPickerDialog(
                                    initialLocation: _addressController.text,
                                  ),
                                );
                            if (picked == null || !mounted) return;
                            final val =
                                (picked.locationName ?? '').trim().isNotEmpty
                                ? picked.locationName!.trim()
                                : picked.formattedCoordinates;
                            if (val.isNotEmpty) {
                              setState(() => _addressController.text = val);
                            }
                          },
                          borderRadius: BorderRadius.circular(4),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 1,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.map_outlined,
                                  size: 14,
                                  color: Color(0xFF0F766E),
                                ),
                                SizedBox(width: 4),
                                Text(
                                  'Google Maps',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFF0F766E),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    TextFormField(controller: _addressController),
                  ],
                ),
                const SizedBox(height: 22),
                _sectionTitle('Primary Contact'),
                _pair(
                  _field(
                    'Contact Name *',
                    _nameController,
                    validator: (v) =>
                        Validators.required(v, message: 'Name required'),
                  ),
                  _field('Designation', _designationController),
                ),
                const SizedBox(height: 14),
                _pair(
                  _field(
                    'Phone / Mobile *',
                    _phoneController,
                    validator: Validators.phone,
                  ),
                  _field(
                    'Email *',
                    _emailController,
                    validator: Validators.email,
                  ),
                ),
                const SizedBox(height: 22),
                _sectionTitle('Secondary Contact'),
                _pair(
                  _field('Contact Name 2', _contactName2Controller),
                  _field('Designation 2', _designation2Controller),
                ),
                const SizedBox(height: 14),
                _pair(
                  _field('Mobile Number 2', _mobile2Controller),
                  _field('Contact Number 2', _contact2Controller),
                ),
                const SizedBox(height: 22),
                _field('Remarks', _remarksController, maxLines: 3),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton(
                      onPressed: _submit,
                      child: Text(
                        _isEditing ? 'Update Customer' : 'Save Customer',
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
