class ActivityModel {
  final String id;
  final String? leadId;
  final String? dealId;
  final String type;
  final String description;
  final String createdBy;
  final DateTime createdAt;
  final bool isCompleted;
  final DateTime? completedAt;

  ActivityModel({
    required this.id,
    this.leadId,
    this.dealId,
    required this.type,
    required this.description,
    required this.createdBy,
    required this.createdAt,
    this.isCompleted = false,
    this.completedAt,
  });

  factory ActivityModel.fromJson(Map<String, dynamic> json) {
    final rawCompleted = json['is_completed'];
    final completedAt = json['completed_at'] != null
        ? DateTime.tryParse(json['completed_at'].toString())?.toLocal()
        : null;
    final isCompleted =
        rawCompleted == true ||
        rawCompleted?.toString().toLowerCase() == 'true' ||
        completedAt != null;

    return ActivityModel(
      id: json['id'] as String? ?? '',
      leadId: json['lead_id'] as String?,
      dealId: json['deal_id'] as String?,
      type: json['type'] as String? ?? 'note',
      description:
          json['description'] as String? ?? json['summary'] as String? ?? '',
      createdBy: json['created_by'] as String? ?? 'System',
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())?.toLocal() ??
                DateTime.now()
          : (json['occurred_at'] != null
                ? DateTime.tryParse(
                        json['occurred_at'].toString(),
                      )?.toLocal() ??
                      DateTime.now()
                : DateTime.now()),
      isCompleted: isCompleted,
      completedAt: completedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'lead_id': leadId,
      'deal_id': dealId,
      'type': type,
      'description': description,
      'created_by': createdBy,
      'created_at': createdAt.toIso8601String(),
      'is_completed': isCompleted,
      if (completedAt != null) 'completed_at': completedAt!.toIso8601String(),
    };
  }

  ActivityModel copyWith({
    String? id,
    String? leadId,
    String? dealId,
    String? type,
    String? description,
    String? createdBy,
    DateTime? createdAt,
    bool? isCompleted,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return ActivityModel(
      id: id ?? this.id,
      leadId: leadId ?? this.leadId,
      dealId: dealId ?? this.dealId,
      type: type ?? this.type,
      description: description ?? this.description,
      createdBy: createdBy ?? this.createdBy,
      createdAt: createdAt ?? this.createdAt,
      isCompleted: isCompleted ?? this.isCompleted,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }
}
