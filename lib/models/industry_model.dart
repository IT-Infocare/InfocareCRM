class IndustryModel {
  final String id;
  final String code;
  final String name;
  final bool isActive;

  IndustryModel({
    required this.id,
    required this.code,
    required this.name,
    this.isActive = true,
  });

  factory IndustryModel.fromJson(Map<String, dynamic> json) {
    return IndustryModel(
      id: json['id']?.toString() ?? '',
      code: json['code']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      isActive: json['is_active'] != false,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'code': code,
    'name': name,
    'is_active': isActive,
  };

  String get label => code.isEmpty ? name : '$name ($code)';
}
