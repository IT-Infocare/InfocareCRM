import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import '../../../config/app_theme.dart';
import '../../../controllers/lead_controller.dart';
import '../../../models/lead_model.dart';
import '../../../utils/date_utils.dart';

/// Dialog to mark the lead's current follow-up as completed, log outcome notes,
/// and optionally schedule the next follow-up in one step.
class CompleteFollowUpDialog extends StatefulWidget {
  final LeadModel lead;

  const CompleteFollowUpDialog({super.key, required this.lead});

  @override
  State<CompleteFollowUpDialog> createState() => _CompleteFollowUpDialogState();
}

class _CompleteFollowUpDialogState extends State<CompleteFollowUpDialog> {
  final _notesController = TextEditingController();
  bool _scheduleNext = false;
  late DateTime _nextFollowUpAt;
  String _nextFollowUpType = 'call';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _nextFollowUpAt = DateTime(tomorrow.year, tomorrow.month, tomorrow.day, 10, 0);
    _nextFollowUpType =
        (widget.lead.nextFollowUpType ?? 'call').toLowerCase() == 'visit'
        ? 'visit'
        : 'call';
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickNextDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _nextFollowUpAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_nextFollowUpAt),
    );
    if (!mounted) return;
    setState(() {
      _nextFollowUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _nextFollowUpAt.hour,
        time?.minute ?? _nextFollowUpAt.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await Get.find<LeadController>().completeLeadFollowUp(
      widget.lead,
      notes: _notesController.text.trim(),
      nextFollowUpAt: _scheduleNext ? _nextFollowUpAt : null,
      nextFollowUpType: _scheduleNext ? _nextFollowUpType : null,
      showSnackbar: false,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
      Get.snackbar(
        'Follow-up Completed',
        _scheduleNext
            ? 'Marked completed & next follow-up scheduled for ${AppDateUtils.formatFormDateTime(_nextFollowUpAt)}'
            : 'Follow-up marked as completed',
        backgroundColor: const Color(0xFF0F766E),
        colorText: Colors.white,
      );
    } else {
      Get.snackbar('Error', 'Failed to complete follow-up');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.lead;
    final currentLabel = lead.nextFollowUpAt != null
        ? '${AppDateUtils.formatFollowUp(lead.nextFollowUpAt!)}${(lead.nextFollowUpType ?? '').isNotEmpty ? ' (${lead.nextFollowUpType!.capitalizeFirst})' : ''}'
        : 'Scheduled follow-up';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Mark Follow-up Completed',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF0FDFA),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFF99F6E4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.event_available_outlined,
                        size: 18,
                        color: AppTheme.primaryTeal,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          currentLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Outcome / Notes (optional)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. Spoke with client, sent revised quotation...',
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () => setState(() => _scheduleNext = !_scheduleNext),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _scheduleNext,
                          activeColor: AppTheme.primaryTeal,
                          onChanged: (v) =>
                              setState(() => _scheduleNext = v ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            'Schedule another / next follow-up',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_scheduleNext) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Next Date & Time',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: _pickNextDateTime,
                              borderRadius: BorderRadius.circular(8),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                  ),
                                ),
                                child: Text(
                                  AppDateUtils.formatFormDateTime(
                                    _nextFollowUpAt,
                                  ),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Type',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _nextFollowUpType,
                              items: const [
                                DropdownMenuItem(
                                  value: 'call',
                                  child: Text('Call'),
                                ),
                                DropdownMenuItem(
                                  value: 'visit',
                                  child: Text('Visit'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _nextFollowUpType = v);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryTeal,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_outline, size: 16),
                        label: Text(
                          _scheduleNext
                              ? 'Complete & Schedule Next'
                              : 'Mark Completed',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog to add or reschedule a lead's next follow-up date, time, and type.
class ScheduleFollowUpDialog extends StatefulWidget {
  final LeadModel lead;
  final bool isReschedule;

  const ScheduleFollowUpDialog({
    super.key,
    required this.lead,
    this.isReschedule = false,
  });

  @override
  State<ScheduleFollowUpDialog> createState() => _ScheduleFollowUpDialogState();
}

class _ScheduleFollowUpDialogState extends State<ScheduleFollowUpDialog> {
  final _notesController = TextEditingController();
  late DateTime _followUpAt;
  late String _followUpType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    final defaultNext = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      10,
      0,
    );
    if (widget.isReschedule &&
        widget.lead.nextFollowUpAt != null &&
        widget.lead.nextFollowUpAt!.isBefore(DateTime.now())) {
      _followUpAt = defaultNext;
    } else {
      _followUpAt = widget.lead.nextFollowUpAt ?? defaultNext;
    }
    _followUpType =
        (widget.lead.nextFollowUpType ?? 'call').toLowerCase() == 'visit'
        ? 'visit'
        : 'call';
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _pickDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _followUpAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_followUpAt),
    );
    if (!mounted) return;
    setState(() {
      _followUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _followUpAt.hour,
        time?.minute ?? _followUpAt.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await Get.find<LeadController>().scheduleLeadFollowUp(
      widget.lead,
      nextFollowUpAt: _followUpAt,
      nextFollowUpType: _followUpType,
      isReschedule: widget.isReschedule,
      notes: _notesController.text.trim(),
      showSnackbar: false,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
      Get.snackbar(
        widget.isReschedule ? 'Follow-up Rescheduled' : 'Follow-up Scheduled',
        'Next follow-up set for ${AppDateUtils.formatFormDateTime(_followUpAt)}',
        backgroundColor: const Color(0xFF0F766E),
        colorText: Colors.white,
      );
    } else {
      Get.snackbar('Error', 'Failed to schedule follow-up');
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasExisting = widget.lead.nextFollowUpAt != null;
    final title = widget.isReschedule
        ? 'Reschedule Follow-up'
        : (hasExisting ? 'Schedule Next Follow-up' : 'Add Follow-up');

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                if (widget.isReschedule &&
                    widget.lead.nextFollowUpAt != null) ...[
                  const SizedBox(height: 8),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF0FDFA),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFF99F6E4)),
                    ),
                    child: Text(
                      'Current: ${AppDateUtils.formatFollowUp(widget.lead.nextFollowUpAt!)}'
                      '${(widget.lead.nextFollowUpType ?? '').isNotEmpty ? ' (${widget.lead.nextFollowUpType!.capitalizeFirst})' : ''}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                Text(
                  widget.isReschedule
                      ? 'New Follow-up Date & Time'
                      : 'Follow-up Date & Time',
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(height: 6),
                InkWell(
                  onTap: _pickDateTime,
                  borderRadius: BorderRadius.circular(8),
                  child: InputDecorator(
                    decoration: const InputDecoration(
                      prefixIcon: Icon(Icons.calendar_today_outlined, size: 18),
                    ),
                    child: Text(
                      AppDateUtils.formatFormDateTime(_followUpAt),
                      style: const TextStyle(fontSize: 13),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Follow-up Type',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<String>(
                  initialValue: _followUpType,
                  items: const [
                    DropdownMenuItem(value: 'call', child: Text('Call')),
                    DropdownMenuItem(value: 'visit', child: Text('Visit')),
                  ],
                  onChanged: (v) {
                    if (v != null) setState(() => _followUpType = v);
                  },
                ),
                if (widget.isReschedule) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Reason / Notes (optional)',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  TextField(
                    controller: _notesController,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      hintText: 'e.g. Client requested callback tomorrow...',
                    ),
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Cancel'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryTeal,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.event_outlined, size: 16),
                        label: Text(
                          widget.isReschedule
                              ? 'Reschedule Follow-up'
                              : 'Save Follow-up',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog to record that the scheduled follow-up was NOT completed (e.g. no answer)
/// with an optional reason and optional reschedule.
class NotCompletedFollowUpDialog extends StatefulWidget {
  final LeadModel lead;

  const NotCompletedFollowUpDialog({super.key, required this.lead});

  @override
  State<NotCompletedFollowUpDialog> createState() =>
      _NotCompletedFollowUpDialogState();
}

class _NotCompletedFollowUpDialogState
    extends State<NotCompletedFollowUpDialog> {
  final _reasonController = TextEditingController();
  bool _rescheduleNext = false;
  late DateTime _nextFollowUpAt;
  late String _nextFollowUpType;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final tomorrow = DateTime.now().add(const Duration(days: 1));
    _nextFollowUpAt = DateTime(
      tomorrow.year,
      tomorrow.month,
      tomorrow.day,
      10,
      0,
    );
    _nextFollowUpType =
        (widget.lead.nextFollowUpType ?? 'call').toLowerCase() == 'visit'
        ? 'visit'
        : 'call';
  }

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _pickNextDateTime() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _nextFollowUpAt,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_nextFollowUpAt),
    );
    if (!mounted) return;
    setState(() {
      _nextFollowUpAt = DateTime(
        date.year,
        date.month,
        date.day,
        time?.hour ?? _nextFollowUpAt.hour,
        time?.minute ?? _nextFollowUpAt.minute,
      );
    });
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await Get.find<LeadController>().markLeadFollowUpNotCompleted(
      widget.lead,
      reason: _reasonController.text.trim(),
      nextFollowUpAt: _rescheduleNext ? _nextFollowUpAt : null,
      nextFollowUpType: _rescheduleNext ? _nextFollowUpType : null,
      showSnackbar: false,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
      Get.snackbar(
        'Follow-up Updated',
        _rescheduleNext
            ? 'Marked not completed & rescheduled for ${AppDateUtils.formatFormDateTime(_nextFollowUpAt)}'
            : 'Follow-up marked as not completed',
        backgroundColor: const Color(0xFFD97706),
        colorText: Colors.white,
      );
    } else {
      Get.snackbar('Error', 'Failed to update follow-up');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.lead;
    final currentLabel = lead.nextFollowUpAt != null
        ? '${AppDateUtils.formatFollowUp(lead.nextFollowUpAt!)}${(lead.nextFollowUpType ?? '').isNotEmpty ? ' (${lead.nextFollowUpType!.capitalizeFirst})' : ''}'
        : 'Scheduled follow-up';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Did Not Complete Follow-up',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        size: 18,
                        color: Color(0xFFD97706),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          currentLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reason / Notes (optional)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText:
                        'e.g. No answer, client unavailable, site closed...',
                  ),
                ),
                const SizedBox(height: 16),
                InkWell(
                  onTap: () =>
                      setState(() => _rescheduleNext = !_rescheduleNext),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Checkbox(
                          value: _rescheduleNext,
                          activeColor: const Color(0xFFD97706),
                          onChanged: (v) =>
                              setState(() => _rescheduleNext = v ?? false),
                        ),
                        const Expanded(
                          child: Text(
                            'Reschedule for another date & time',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (_rescheduleNext) ...[
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        flex: 3,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'New Date & Time',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            InkWell(
                              onTap: _pickNextDateTime,
                              borderRadius: BorderRadius.circular(8),
                              child: InputDecorator(
                                decoration: const InputDecoration(
                                  prefixIcon: Icon(
                                    Icons.calendar_today_outlined,
                                    size: 16,
                                  ),
                                ),
                                child: Text(
                                  AppDateUtils.formatFormDateTime(
                                    _nextFollowUpAt,
                                  ),
                                  style: const TextStyle(fontSize: 13),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        flex: 2,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Type',
                              style: TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 12,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DropdownButtonFormField<String>(
                              initialValue: _nextFollowUpType,
                              items: const [
                                DropdownMenuItem(
                                  value: 'call',
                                  child: Text('Call'),
                                ),
                                DropdownMenuItem(
                                  value: 'visit',
                                  child: Text('Visit'),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _nextFollowUpType = v);
                                }
                              },
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Back'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFD97706),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.error_outline, size: 16),
                        label: Text(
                          _rescheduleNext
                              ? 'Save & Reschedule'
                              : 'Mark Not Completed',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Dialog to cancel the lead's scheduled follow-up and optionally record a reason.
class CancelFollowUpDialog extends StatefulWidget {
  final LeadModel lead;

  const CancelFollowUpDialog({super.key, required this.lead});

  @override
  State<CancelFollowUpDialog> createState() => _CancelFollowUpDialogState();
}

class _CancelFollowUpDialogState extends State<CancelFollowUpDialog> {
  final _reasonController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _reasonController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_saving) return;
    setState(() => _saving = true);
    final ok = await Get.find<LeadController>().cancelLeadFollowUp(
      widget.lead,
      reason: _reasonController.text.trim(),
      showSnackbar: false,
    );
    if (!mounted) return;
    setState(() => _saving = false);
    if (ok) {
      Navigator.of(context).pop(true);
      Get.snackbar(
        'Follow-up Cancelled',
        'Scheduled follow-up has been cancelled',
        backgroundColor: const Color(0xFFDC2626),
        colorText: Colors.white,
      );
    } else {
      Get.snackbar('Error', 'Failed to cancel follow-up');
    }
  }

  @override
  Widget build(BuildContext context) {
    final lead = widget.lead;
    final currentLabel = lead.nextFollowUpAt != null
        ? '${AppDateUtils.formatFollowUp(lead.nextFollowUpAt!)}${(lead.nextFollowUpType ?? '').isNotEmpty ? ' (${lead.nextFollowUpType!.capitalizeFirst})' : ''}'
        : 'Scheduled follow-up';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'Cancel Follow-up',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, size: 20),
                      onPressed: _saving
                          ? null
                          : () => Navigator.of(context).pop(false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFFECACA)),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.cancel_outlined,
                        size: 18,
                        color: Color(0xFFDC2626),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          currentLabel,
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: AppTheme.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Reason for cancellation (optional)',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                ),
                const SizedBox(height: 6),
                TextField(
                  controller: _reasonController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    hintText: 'e.g. Requirement on hold, client postponed...',
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 12,
                    runSpacing: 8,
                    children: [
                      OutlinedButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.of(context).pop(false),
                        child: const Text('Keep Follow-up'),
                      ),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFFDC2626),
                          foregroundColor: Colors.white,
                        ),
                        onPressed: _saving ? null : _submit,
                        icon: _saving
                            ? const SizedBox(
                                width: 14,
                                height: 14,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.cancel_outlined, size: 16),
                        label: const Text('Confirm Cancel'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
