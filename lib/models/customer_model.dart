class CustomerModel {
  final String id;
  final String name;
  final String? companyName;
  final String email;
  final String phone;
  final String? whatsappNumber;
  final String branch;
  final String? emirate;
  final String? address;
  final String? designation;
  final String? contactNumber2;
  final String? contactName2;
  final String? designation2;
  final String? mobileNumber2;
  final String? remarks;
  final String? industryId;
  final num totalRevenue;
  final int totalDeals;
  final DateTime? createdAt;

  CustomerModel({
    required this.id,
    required this.name,
    this.companyName,
    required this.email,
    required this.phone,
    this.whatsappNumber,
    required this.branch,
    this.emirate,
    this.address,
    this.designation,
    this.contactNumber2,
    this.contactName2,
    this.designation2,
    this.mobileNumber2,
    this.remarks,
    this.industryId,
    this.totalRevenue = 0,
    this.totalDeals = 0,
    this.createdAt,
  });

  factory CustomerModel.fromJson(Map<String, dynamic> json) {
    num parseNum(dynamic val) {
      if (val == null) return 0;
      if (val is num) return val;
      if (val is String) return num.tryParse(val) ?? 0;
      return 0;
    }

    int parseInt(dynamic val) {
      if (val == null) return 0;
      if (val is int) return val;
      if (val is num) return val.toInt();
      if (val is String) {
        return int.tryParse(val) ?? (double.tryParse(val)?.toInt() ?? 0);
      }
      return 0;
    }

    return CustomerModel(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      companyName: json['company_name']?.toString(),
      email: json['email']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      whatsappNumber: json['whatsapp_number']?.toString(),
      branch: json['branch']?.toString() ?? 'Dubai',
      emirate: json['emirate']?.toString(),
      address: json['address']?.toString(),
      designation: json['designation']?.toString(),
      contactNumber2: json['contact_number_2']?.toString(),
      contactName2: json['contact_name_2']?.toString(),
      designation2: json['designation_2']?.toString(),
      mobileNumber2: json['mobile_number_2']?.toString(),
      remarks: json['remarks']?.toString(),
      industryId: json['industry_id']?.toString(),
      totalRevenue: parseNum(json['total_revenue']),
      totalDeals: parseInt(json['total_deals']),
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'company_name': companyName,
      'email': email,
      'phone': phone,
      'whatsapp_number': whatsappNumber,
      'branch': branch,
      'emirate': emirate,
      'address': address,
      'designation': designation,
      'contact_number_2': contactNumber2,
      'contact_name_2': contactName2,
      'designation_2': designation2,
      'mobile_number_2': mobileNumber2,
      'remarks': remarks,
      'industry_id': industryId,
      'total_revenue': totalRevenue,
      'total_deals': totalDeals,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}
