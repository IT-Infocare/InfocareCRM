class DesignationModel {
  final String id;
  final String name;
  final bool isActive;

  DesignationModel({
    required this.id,
    required this.name,
    this.isActive = true,
  });

  factory DesignationModel.fromJson(Map<String, dynamic> json) {
    return DesignationModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isActive: json['is_active'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'is_active': isActive,
  };
}
