class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.countryCode,
    required this.phone,
    required this.accessAll,
  });

  final int id;
  final String name;
  final String countryCode;
  final String phone;
  final bool accessAll;

  factory UserModel.fromJson(Map<String, dynamic> j) => UserModel(
        id: int.tryParse('${j['property_operation_executive_id']}') ?? 0,
        name: '${j['poe_name'] ?? ''}',
        countryCode: '${j['poe_country_code'] ?? ''}',
        phone: '${j['poe_phone_no'] ?? ''}',
        accessAll: '${j['poe_access_all']}' == '1',
      );

  Map<String, dynamic> toJson() => {
        'property_operation_executive_id': id,
        'poe_name': name,
        'poe_country_code': countryCode,
        'poe_phone_no': phone,
        'poe_access_all': accessAll ? 1 : 0,
      };
}

class OtpRequest {
  const OtpRequest({required this.poeId, this.debugOtp});

  final int poeId;
  final String? debugOtp;

  factory OtpRequest.fromJson(Map<String, dynamic> j) {
    final id = int.tryParse('${j['property_operation_executive_id']}');
    if (id == null) throw const FormatException('Missing executive id');
    return OtpRequest(poeId: id, debugOtp: j['debug_otp']?.toString());
  }
}