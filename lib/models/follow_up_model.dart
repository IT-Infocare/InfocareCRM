/// A reminder returned by GET /dashboard/follow-ups (a task or a lead follow-up).
class FollowUpItem {
  final String kind; // 'task' | 'lead'
  final String id;
  final String title;
  final DateTime dueAt;
  final String? type; // 'visit' | 'call' | null
  final String? status;
  final String? leadId;
  final String? contactName;
  final String? companyName;
  final String? assigneeId;

  FollowUpItem({
    required this.kind,
    required this.id,
    required this.title,
    required this.dueAt,
    this.type,
    this.status,
    this.leadId,
    this.contactName,
    this.companyName,
    this.assigneeId,
  });

  bool get isTask => kind == 'task';

  /// Lead to open when tapped (lead follow-ups use their own id).
  String? get targetLeadId => isTask ? leadId : id;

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
      leadId: json['lead_id']?.toString(),
      contactName: json['contact_name']?.toString(),
      companyName: json['company_name']?.toString(),
      assigneeId: json['assignee_id']?.toString(),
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
