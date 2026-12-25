import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../config/app_constants.dart';
import '../../../config/app_theme.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/lead_controller.dart';
import '../../../controllers/settings_controller.dart';
import '../../../models/lead_model.dart';
import '../../../utils/date_utils.dart';
import '../../../utils/google_maps_utils.dart';
import '../../../utils/validators.dart';
import '../../../widgets/designation_dropdown.dart';
import '../../../widgets/google_maps_picker_dialog.dart';
import '../../../widgets/industry_dropdown.dart';

class LeadFormDialog extends StatefulWidget {
  final LeadModel? lead;

  const LeadFormDialog({super.key, this.lead});

  @override
  State<LeadFormDialog> createState() => _LeadFormDialogState();
}

class _LeadFormDialogState extends State<LeadFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _companyController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _requirementController;
  late final TextEditingController _valueController;
  late final TextEditingController _locationController;
  late final TextEditingController _coordinatesController;
  late final TextEditingController _productController;

  static const List<Map<String, String>> _defaultBranches = [
    {
      'id': '3eca26c2-6156-4a1c-972b-75d9bf8d2329',
      'name': 'Dubai',
      'code': 'Dubai',
    },
    {
      'id': '8bfa9d6b-78e1-4419-aec2-670481aa1c75',
      'name': 'RAK',
      'code': 'RAK',
    },
    {
      'id': '58a0094b-70cd-43be-acf9-4b322edb487c',
      'name': 'Sharjah',
      'code': 'Sharjah',
    },
  ];

  String _selectedSource = 'website';
  String? _industryId;
  String? _designation;
  String? _designation2;
  late final TextEditingController _contactName2Controller;
  late final TextEditingController _contactNumber2Controller;
  String _selectedBranchId = 'br_01';
  bool _createCustomer = true;
  bool _isSubmitting = false;
  late DateTime _createdDate;
  bool _createdDateChanged = false;
  DateTime? _nextFollowUpAt;
  String? _nextFollowUpType;

  @override
  void initState() {
    super.initState();
    final l = widget.lead;
    _createdDate = l?.createdAt ?? DateTime.now();
    _nextFollowUpAt = l?.nextFollowUpAt;
    _nextFollowUpType = l?.nextFollowUpType;
    _nameController = TextEditingController(text: l?.contactName ?? '');
    _companyController = TextEditingController(text: l?.companyName ?? '');
    _phoneController = TextEditingController(text: l?.phone ?? '');
    _emailController = TextEditingController(text: l?.email ?? '');
    _requirementController = TextEditingController(text: l?.requirement ?? '');
    _valueController = TextEditingController(
      text: (l != null && l.estimatedValue > 0)
          ? l.estimatedValue.toString()
          : '',
    );
    _locationController = TextEditingController(text: l?.location ?? '');
    _coordinatesController = TextEditingController(
      text: (l != null && l.latitude != null && l.longitude != null)
          ? '${l.latitude}, ${l.longitude}'
          : '',
    );
    _productController = TextEditingController(text: l?.productInterest ?? '');

    _industryId = l?.industryId;
    _designation = l?.designation;
    _designation2 = l?.designation2;
    _contactName2Controller = TextEditingController(
      text: l?.contactName2 ?? '',
    );
    _contactNumber2Controller = TextEditingController(
      text: l?.contactNumber2 ?? '',
    );

    if (l != null && AppConstants.leadSources.contains(l.source)) {
      _selectedSource = l.source;
    }

    final branches = _getAvailableBranches();
    if (branches.isNotEmpty) {
      if (l != null) {
        if (l.branchId != null && branches.any((b) => b['id'] == l.branchId)) {
          _selectedBranchId = l.branchId!;
        } else if (branches.any(
          (b) =>
              b['code']?.toLowerCase() == l.branch.toLowerCase() ||
              b['name']?.toLowerCase() == l.branch.toLowerCase(),
        )) {
          _selectedBranchId = branches.firstWhere(
            (b) =>
                b['code']?.toLowerCase() == l.branch.toLowerCase() ||
                b['name']?.toLowerCase() == l.branch.toLowerCase(),
          )['id']!;
        } else {
          _selectedBranchId = branches.first['id']!;
        }
      } else {
        // Default new leads to the currently active header/user branch so they
        // appear immediately in the current Lead Inbox view.
        final defaultBranch = Get.isRegistered<AuthController>()
            ? AuthController.to.defaultBranchForNewRecord.trim().toLowerCase()
            : '';
        final matched = defaultBranch.isNotEmpty
            ? branches.firstWhereOrNull(
                (b) =>
                    (b['code'] ?? '').toLowerCase() == defaultBranch ||
                    (b['name'] ?? '').toLowerCase() == defaultBranch ||
                    (b['id'] ?? '').toLowerCase() == defaultBranch,
              )
            : null;
        _selectedBranchId = (matched ?? branches.first)['id']!;
      }
    }
  }

  List<Map<String, String>> _getAvailableBranches() {
    if (Get.isRegistered<AuthController>() &&
        AuthController.to.selectableBranches.isNotEmpty) {
      return AuthController.to.selectableBranches
          .map(
            (b) => {
              'id': b.id,
              'name': b.displayShortName,
              'code': b.displayShortName,
            },
          )
          .toList();
    }
    if (Get.isRegistered<SettingsController>()) {
      final s = Get.find<SettingsController>();
      if (s.branches.isNotEmpty) {
        return s.branches
            .where((b) => b.isActive)
            .map(
              (b) => {
                'id': b.id,
                'name': b.displayShortName,
                'code': b.displayShortName,
              },
            )
            .toList();
      }
    }
    return _defaultBranches;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _companyController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _requirementController.dispose();
    _valueController.dispose();
    _locationController.dispose();
    _coordinatesController.dispose();
    _productController.dispose();
    _contactName2Controller.dispose();
    _contactNumber2Controller.dispose();
    super.dispose();
  }

  Future<void> _pickCreatedDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _createdDate.isAfter(now) ? now : _createdDate,
      firstDate: DateTime(2000),
      lastDate: now,
    );
    if (picked != null) {
      setState(() {
        // Keep the original time of day so ordering within a day is stable.
        _createdDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _createdDate.hour,
          _createdDate.minute,
        );
        _createdDateChanged = true;
      });
    }
  }

  Future<void> _pickNextFollowUp() async {
    final now = DateTime.now();
    final initial = _nextFollowUpAt ?? now.add(const Duration(days: 1));
    final date = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(now) ? now : initial,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null || !mounted) return;
    setState(() {
      _nextFollowUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      );
      _nextFollowUpType ??= 'call';
    });
  }

  Future<void> _pickLocationFromGoogleMaps() async {
    final result = await Get.dialog<SelectedMapLocation>(
      GoogleMapsPickerDialog(
        initialLocation: _locationController.text,
        initialCoordinates: _coordinatesController.text,
      ),
    );
    if (result == null || !mounted) return;
    setState(() {
      if ((result.locationName ?? '').trim().isNotEmpty) {
        _locationController.text = result.locationName!.trim();
      }
      if (result.hasCoordinates) {
        _coordinatesController.text = result.formattedCoordinates;
      }
    });
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;

    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      try {
        final user = Get.isRegistered<AuthController>()
            ? Get.find<AuthController>().currentUser.value
            : null;
        final branchesList = _getAvailableBranches();
        final selectedBranchObj = branchesList.firstWhere(
          (b) => b['id'] == _selectedBranchId,
          orElse: () => branchesList.first,
        );

        final isEditing = widget.lead != null;

        // Parse coordinates from dedicated input or location input
        double? parsedLat = widget.lead?.latitude;
        double? parsedLng = widget.lead?.longitude;

        final coordText = _coordinatesController.text.trim();
        final locText = _locationController.text.trim();

        final parsedMap =
            GoogleMapsUtils.parseLocationInput(coordText) ??
            GoogleMapsUtils.parseLocationInput(locText);
        if (parsedMap != null && parsedMap.hasCoordinates) {
          parsedLat = parsedMap.latitude;
          parsedLng = parsedMap.longitude;
        }

        final payload = <String, dynamic>{
          'contact_name': _nameController.text.trim(),
          'company_name': _companyController.text.trim().isNotEmpty
              ? _companyController.text.trim()
              : null,
          'phone': _phoneController.text.trim(),
          'email': _emailController.text.trim(),
          'title': _requirementController.text.trim().isNotEmpty
              ? _requirementController.text.trim()
              : '${_companyController.text.trim().isNotEmpty ? _companyController.text.trim() : _nameController.text.trim()} - Enquiry',
          'requirement': _requirementController.text.trim(),
          'location': locText.isNotEmpty
              ? locText
              : (parsedLat != null ? '$parsedLat, $parsedLng' : null),
          if (parsedLat != null) 'latitude': parsedLat,
          if (parsedLng != null) 'longitude': parsedLng,
          'product_interest': _productController.text.trim().isNotEmpty
              ? _productController.text.trim()
              : null,
          'source': _selectedSource,
          'branch_id': selectedBranchObj['id'],
          'branch': selectedBranchObj['code'] ?? selectedBranchObj['name'],
          'estimated_value': double.tryParse(_valueController.text.trim()) ?? 0,
          'industry_id': _industryId,
          'designation': (_designation ?? '').trim().isNotEmpty
              ? _designation!.trim()
              : null,
          'contact_name_2': _contactName2Controller.text.trim().isNotEmpty
              ? _contactName2Controller.text.trim()
              : null,
          'contact_number_2': _contactNumber2Controller.text.trim().isNotEmpty
              ? _contactNumber2Controller.text.trim()
              : null,
          'designation_2': (_designation2 ?? '').trim().isNotEmpty
              ? _designation2!.trim()
              : null,
          'next_follow_up_at': _nextFollowUpAt?.toUtc().toIso8601String(),
          'next_follow_up_type': _nextFollowUpAt == null
              ? null
              : _nextFollowUpType,
        };

        if (isEditing) {
          if (_createdDateChanged) {
            payload['created_at'] = AppDateUtils.toLocalIsoString(_createdDate);
          }
          final success = await Get.find<LeadController>().updateLead(
            widget.lead!.id,
            payload,
          );
          if (success && mounted) {
            Navigator.of(context).pop();
            return;
          }
        } else {
          payload.addAll({
            'owner_id': user?.id,
            'owner_name': user?.name ?? user?.username ?? 'Admin',
            'captured_by': user?.name ?? user?.username ?? 'Admin',
            'status': 'new',
            'stage': 'new',
            'created_at': AppDateUtils.toLocalIsoString(_createdDate),
            'create_customer': _createCustomer,
          });
          final success = await Get.find<LeadController>().createLead(
            payload,
            createCustomer: _createCustomer,
          );
          if (success) {
            // Keep button locked while dialog closes so it cannot be clicked again.
            return;
          }
        }
      } catch (e) {
        Get.snackbar('Error', 'Failed to save lead: $e');
      }
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.lead != null;

    return PopScope(
      canPop: !_isSubmitting,
      child: MouseRegion(
        cursor: _isSubmitting ? SystemMouseCursors.wait : SystemMouseCursors.basic,
        child: Dialog(
          child: AbsorbPointer(
            absorbing: _isSubmitting,
            child: Container(
              width: 600,
              padding: const EdgeInsets.all(28),
              child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isEditing ? 'Edit Lead Details' : 'Create New Lead',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: () => Get.back(),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Company Name *',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _companyController,
                            validator: (v) => Validators.required(
                              v,
                              message: 'Company name is required',
                            ),
                            decoration: const InputDecoration(
                              hintText: 'e.g. Al Maya Trading LLC',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Contact Person *',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _nameController,
                            validator: (v) => Validators.required(
                              v,
                              message: 'Contact person is required',
                            ),
                            decoration: const InputDecoration(
                              hintText: 'e.g. Ahmed Al Mansoori',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                const Text(
                  'Designation',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                DesignationDropdown(
                  value: _designation,
                  onChanged: (v) => setState(() => _designation = v),
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Phone / WhatsApp',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _phoneController,
                            validator: Validators.optionalPhone,
                            decoration: const InputDecoration(
                              hintText: '+971 50 123 4567 (optional)',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Email Address',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _emailController,
                            validator: Validators.optionalEmail,
                            decoration: const InputDecoration(
                              hintText: 'ahmed@company.ae (optional)',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Location / Area',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _locationController,
                            decoration: const InputDecoration(
                              hintText: 'e.g. Al Mirgab, Sharjah',
                              prefixIcon: Icon(
                                Icons.location_on_outlined,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'GPS Coordinates (Lat, Lng)',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _coordinatesController,
                            decoration: InputDecoration(
                              hintText: 'e.g. 25.390607, 55.422953',
                              prefixIcon: const Icon(Icons.gps_fixed, size: 18),
                              suffixIcon: IconButton(
                                tooltip: 'Select location from Google Maps',
                                icon: const Icon(
                                  Icons.add_location_alt_outlined,
                                  size: 18,
                                  color: AppTheme.primaryTeal,
                                ),
                                onPressed: _isSubmitting
                                    ? null
                                    : _pickLocationFromGoogleMaps,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: _isSubmitting
                        ? null
                        : _pickLocationFromGoogleMaps,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppTheme.primaryTeal,
                      side: const BorderSide(color: AppTheme.primaryTeal),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    icon: const Icon(Icons.map_outlined, size: 16),
                    label: const Text(
                      'Select from Google Maps',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Products / Solutions',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _productController,
                            decoration: const InputDecoration(
                              hintText: 'e.g. IP CCTV, Access Control',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Lead Source',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          DropdownButtonFormField<String>(
                            initialValue: _selectedSource,
                            decoration: const InputDecoration(),
                            items: AppConstants.leadSources.map((s) {
                              return DropdownMenuItem(
                                value: s,
                                child: Text(
                                  s.replaceAll('_', ' ').toUpperCase(),
                                ),
                              );
                            }).toList(),
                            onChanged: (v) {
                              if (v != null) {
                                setState(() => _selectedSource = v);
                              }
                            },
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Branch',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Builder(
                            builder: (context) {
                              final branchesList = _getAvailableBranches();
                              final validValue =
                                  branchesList.any(
                                    (b) => b['id'] == _selectedBranchId,
                                  )
                                  ? _selectedBranchId
                                  : branchesList.first['id'];
                              return DropdownButtonFormField<String>(
                                initialValue: validValue,
                                decoration: const InputDecoration(),
                                items: branchesList.map((b) {
                                  return DropdownMenuItem<String>(
                                    value: b['id']!,
                                    child: Text(b['code'] ?? b['name']!),
                                  );
                                }).toList(),
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _selectedBranchId = v);
                                  }
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                const Text(
                  'Secondary Contact (optional)',
                  style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                ),
                const SizedBox(height: 10),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Contact Name 2',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _contactName2Controller,
                            decoration: const InputDecoration(
                              hintText: 'Secondary contact name',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Contact Number 2',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 6),
                          TextFormField(
                            controller: _contactNumber2Controller,
                            decoration: const InputDecoration(
                              hintText: '+971 50 123 4567',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text(
                  'Designation 2',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                DesignationDropdown(
                  value: _designation2,
                  onChanged: (v) => setState(() => _designation2 = v),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Industry',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                IndustryDropdown(
                  value: _industryId,
                  onChanged: (v) => setState(() => _industryId = v),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Requirement Details',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _requirementController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText:
                        'Describe project scope (optional, e.g., 40 IP CCTV camera system installation)...',
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Created Date',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _isSubmitting ? null : _pickCreatedDate,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(AppDateUtils.formatFormDate(_createdDate)),
                  ),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Next Follow-up',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: InkWell(
                        onTap: _isSubmitting ? null : _pickNextFollowUp,
                        child: InputDecorator(
                          decoration: InputDecoration(
                            prefixIcon: const Icon(
                              Icons.event_outlined,
                              size: 18,
                            ),
                            hintText: 'Not scheduled',
                            suffixIcon: _nextFollowUpAt == null
                                ? null
                                : IconButton(
                                    tooltip: 'Clear follow-up',
                                    icon: const Icon(Icons.close, size: 16),
                                    onPressed: _isSubmitting
                                        ? null
                                        : () => setState(() {
                                            _nextFollowUpAt = null;
                                            _nextFollowUpType = null;
                                          }),
                                  ),
                          ),
                          child: Text(
                            _nextFollowUpAt == null
                                ? 'Not scheduled'
                                : AppDateUtils.formatFormDateTime(
                                    _nextFollowUpAt!,
                                  ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 2,
                      child: DropdownButtonFormField<String>(
                        initialValue: _nextFollowUpType,
                        hint: const Text('Type'),
                        items: const [
                          DropdownMenuItem(
                            value: 'visit',
                            child: Text('Visit'),
                          ),
                          DropdownMenuItem(value: 'call', child: Text('Call')),
                        ],
                        onChanged: _isSubmitting || _nextFollowUpAt == null
                            ? null
                            : (v) => setState(() => _nextFollowUpType = v),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                const Text(
                  'Estimated Deal Value (AED)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _valueController,
                  keyboardType: TextInputType.number,
                  validator: Validators.number,
                  decoration: const InputDecoration(hintText: '45000'),
                ),
                const SizedBox(height: 16),

                if (!isEditing) ...[
                  Material(
                    color: AppTheme.accentTealBg,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                      side: const BorderSide(color: AppTheme.border),
                    ),
                    clipBehavior: Clip.antiAlias,
                    child: SwitchListTile(
                      title: const Text(
                        'Auto-create Customer Record',
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          fontSize: 13,
                        ),
                      ),
                      subtitle: const Text(
                        'Creates entry in Customers table & links Customer ID to Lead',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                      value: _createCustomer,
                      activeThumbColor: AppTheme.primaryTeal,
                      onChanged: (v) => setState(() => _createCustomer = v),
                    ),
                  ),
                  const SizedBox(height: 24),
                ] else
                  const SizedBox(height: 8),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    OutlinedButton(
                      onPressed: _isSubmitting ? null : () => Get.back(),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 12),
                    ElevatedButton.icon(
                      onPressed: _isSubmitting ? null : _submit,
                      icon: _isSubmitting
                          ? const Icon(Icons.hourglass_top_rounded, size: 16)
                          : const Icon(Icons.save_outlined, size: 16),
                      label: Text(
                        _isSubmitting
                            ? 'Saving...'
                            : (isEditing ? 'Save Changes' : 'Save Lead'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
    ),
    ),
    );
  }
}
