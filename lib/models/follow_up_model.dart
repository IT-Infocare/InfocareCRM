/// A reminder returned by GET /dashboard/follow-ups (a task or a lead follow-up).
class FollowUpItem {
  final String kind; // 'task' | 'lead'
  final String id;
  final String title;
  final DateTime dueAt;
  final String? type; // 'visit' | 'call' | null
  final String? status;
  final String? stage;
  final String? priority;
  final String? leadId;
  final String? contactName;
  final String? companyName;
  final String? phone;
  final String? requirement;
  final String? branch;
  final String? assigneeId;
  final String? ownerId;
  final String? ownerName;

  FollowUpItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.dueAt,
    this.type,
    this.status,
    this.stage,
    this.priority,
    this.leadId,
    this.contactName,
    this.companyName,
    this.phone,
    this.requirement,
    this.branch,
    this.assigneeId,
    this.ownerId,
    this.ownerName,
  });

  bool get isTask => kind == 'task';

  /// Lead to open when tapped (lead follow-ups use their own id).
  String? get targetLeadId => isTask ? leadId : id;

  /// Primary heading: Company Name first for leads (matching the leads table), else title/contact.
  String get displayHeading {
    if (!isTask && (companyName ?? '').trim().isNotEmpty) {
      return companyName!.trim();
    }
    if (title.trim().isNotEmpty) return title.trim();
    if ((contactName ?? '').trim().isNotEmpty) return contactName!.trim();
    return isTask ? 'Task' : 'Lead Follow-up';
  }

  /// Secondary contact line when different from the heading.
  String? get displayContact {
    final c = (contactName ?? '').trim();
    if (c.isEmpty) return null;
    if (c.toLowerCase() == displayHeading.toLowerCase()) return null;
    return c;
  }

  /// Human-readable follow-up type label (Call, Visit, Task, etc.).
  String get typeLabel {
    final raw = (type ?? '').trim();
    if (raw.isNotEmpty) {
      return raw[0].toUpperCase() + raw.substring(1).toLowerCase();
    }
    return isTask ? 'Task' : 'Follow-up';
  }

  factory FollowUpItem.fromJson(Map<String, dynamic> json) {
    return FollowUpItem(
      kind: json['kind']?.toString() ?? 'task',
      id: json['id']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      dueAt:
          DateTime.tryParse(json['due_at']?.toString() ?? '')?.toLocal() ??
          DateTime.now(),
      type: json['type']?.toString(),
      status: json['status']?.toString(),
      stage: json['stage']?.toString(),
      priority: json['priority']?.toString(),
      leadId: json['lead_id']?.toString(),
      contactName: json['contact_name']?.toString(),
      companyName: json['company_name']?.toString(),
      phone: json['phone']?.toString(),
      requirement: json['requirement']?.toString(),
      branch: json['branch']?.toString(),
      assigneeId: json['assignee_id']?.toString(),
      ownerId: json['owner_id']?.toString(),
      ownerName: json['owner_name']?.toString(),
    );
  }
}

class FollowUpsData {
  final List<FollowUpItem> overdue;
  final List<FollowUpItem> today;
  final List<FollowUpItem> upcoming;

  FollowUpsData({
    this.overdue = const [],
    this.today = const [],
    this.upcoming = const [],
  });

  List<FollowUpItem> get all => [...overdue, ...today, ...upcoming];

  /// Today's follow-ups first, followed by upcoming follow-ups, strictly in
  /// ascending date & time order so the current date is always at the top.
  List<FollowUpItem> get currentAndUpcoming =>
      [...today, ...upcoming]..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  /// Overdue follow-ups in ascending date & time order.
  List<FollowUpItem> get overdueAscending =>
      [...overdue]..sort((a, b) => a.dueAt.compareTo(b.dueAt));

  bool get isEmpty => overdue.isEmpty && today.isEmpty && upcoming.isEmpty;

  factory FollowUpsData.fromJson(Map<String, dynamic> json) {
    List<FollowUpItem> list(dynamic v) => v is List
        ? v
              .whereType<Map>()
              .map((e) => FollowUpItem.fromJson(Map<String, dynamic>.from(e)))
              .toList()
        : <FollowUpItem>[];
    return FollowUpsData(
      overdue: list(json['overdue']),
      today: list(json['today']),
      upcoming: list(json['upcoming']),
    );
  }
}
