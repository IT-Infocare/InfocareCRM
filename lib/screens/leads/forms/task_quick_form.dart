import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../controllers/auth_controller.dart';
import '../../../controllers/task_controller.dart';
import '../../../models/lead_model.dart';
import '../../../services/api_service.dart';
import '../../../services/lead_service.dart';
import '../../../utils/date_utils.dart';
import '../../../utils/validators.dart';

class TaskQuickFormDialog extends StatefulWidget {
  final String? leadId;
  final String? relatedTitle;

  const TaskQuickFormDialog({super.key, this.leadId, this.relatedTitle});

  @override
  State<TaskQuickFormDialog> createState() => _TaskQuickFormDialogState();
}

class _TaskQuickFormDialogState extends State<TaskQuickFormDialog> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  String _priority = 'medium';
  bool _isSubmitting = false;
  bool _isLoadingLeads = false;
  List<LeadModel> _leads = [];
  String? _selectedLeadId;
  DateTime _dueAt = () {
    final t = DateTime.now().add(const Duration(days: 1));
    return DateTime(t.year, t.month, t.day, 10);
  }();

  @override
  void initState() {
    super.initState();
    _selectedLeadId = widget.leadId;
    _loadLeads();
  }

  Future<void> _loadLeads() async {
    setState(() => _isLoadingLeads = true);
    try {
      final api = Get.find<ApiService>();
      final res = await LeadService(api).getLeads(page: 1, limit: 200);
      if (mounted && res.success && res.data != null) {
        setState(() {
          _leads = res.data!;
          if (_selectedLeadId != null &&
              !_leads.any((l) => l.id == _selectedLeadId)) {
            _selectedLeadId = widget.leadId;
          }
        });
      }
    } catch (_) {
      // Optional dropdown; user can still create standalone tasks.
    } finally {
      if (mounted) setState(() => _isLoadingLeads = false);
    }
  }

  String _leadLabel(LeadModel lead) {
    final company = (lead.companyName ?? '').trim();
    final contact = lead.contactName.trim();
    if (company.isNotEmpty && contact.isNotEmpty) {
      return '$company — $contact';
    }
    if (company.isNotEmpty) return company;
    if (contact.isNotEmpty) return contact;
    return lead.requirement.isNotEmpty ? lead.requirement : 'Lead';
  }

  Future<void> _pickDue() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _dueAt.isBefore(now) ? now : _dueAt,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: DateTime(now.year + 5),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (time == null || !mounted) return;
    setState(
      () => _dueAt = DateTime(
        date.year,
        date.month,
        date.day,
        time.hour,
        time.minute,
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isSubmitting) return;
    if (_formKey.currentState!.validate()) {
      setState(() => _isSubmitting = true);
      LeadModel? selectedLead;
      if (_selectedLeadId != null && _selectedLeadId!.isNotEmpty) {
        selectedLead = _leads.firstWhereOrNull((l) => l.id == _selectedLeadId);
      }
      final relatedTitle = selectedLead != null
          ? ((selectedLead.companyName ?? '').trim().isNotEmpty
                ? selectedLead.companyName!.trim()
                : selectedLead.contactName.trim())
          : widget.relatedTitle;

      final taskCtrl = Get.isRegistered<TaskController>()
          ? Get.find<TaskController>()
          : Get.put(TaskController());
      final user = Get.isRegistered<AuthController>()
          ? AuthController.to.currentUser.value
          : null;
      await taskCtrl.createTask({
        'title': _titleController.text.trim(),
        'description': _descController.text.trim(),
        if (_selectedLeadId != null && _selectedLeadId!.isNotEmpty)
          'lead_id': _selectedLeadId,
        if (relatedTitle != null && relatedTitle.isNotEmpty)
          'related_to_title': relatedTitle,
        if (selectedLead != null && selectedLead.branch.trim().isNotEmpty)
          'branch': selectedLead.branch.trim(),
        'assigned_user_id': user?.id ?? '',
        'assigned_user_name': user?.name ?? 'Unassigned',
        'due_date': _dueAt.toIso8601String(),
        'due_at': _dueAt.toUtc().toIso8601String(),
        'priority': _priority,
        'status': 'pending',
      });
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final validLeadValue =
        (_selectedLeadId != null && _leads.any((l) => l.id == _selectedLeadId))
        ? _selectedLeadId
        : null;

    return Dialog(
      child: Container(
        width: 480,
        padding: const EdgeInsets.all(24),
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
                    const Text(
                      'Add Follow-Up Task',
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
                const Text(
                  'Task Title *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _titleController,
                  validator: (v) =>
                      Validators.required(v, message: 'Title required'),
                  decoration: const InputDecoration(
                    hintText: 'e.g. Call client to follow up on quote',
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Related Lead',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String?>(
                  initialValue: validLeadValue,
                  isExpanded: true,
                  decoration: InputDecoration(
                    hintText: _isLoadingLeads
                        ? 'Loading leads...'
                        : 'Select a lead (optional)',
                  ),
                  items: [
                    const DropdownMenuItem<String?>(
                      value: null,
                      child: Text('— None (Internal Task) —'),
                    ),
                    ..._leads.map(
                      (lead) => DropdownMenuItem<String?>(
                        value: lead.id,
                        child: Text(
                          _leadLabel(lead),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                  onChanged: _isSubmitting || _isLoadingLeads
                      ? null
                      : (v) => setState(() => _selectedLeadId = v),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Due Date & Time *',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _isSubmitting ? null : _pickDue,
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.event_outlined, size: 18),
                    ),
                    child: Text(AppDateUtils.formatFormDateTime(_dueAt)),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Priority',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _priority,
                  items: ['low', 'medium', 'high', 'urgent'].map((p) {
                    return DropdownMenuItem(
                      value: p,
                      child: Text(p.toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) setState(() => _priority = v);
                  },
                ),
                const SizedBox(height: 16),
                const Text(
                  'Task Description',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextFormField(
                  controller: _descController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'Optional instructions...',
                  ),
                ),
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
                      onPressed: _isSubmitting ? null : _submit,
                      child: _isSubmitting
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Create Task'),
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
