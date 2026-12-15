int toInt(dynamic v) => int.tryParse('$v') ?? 0;

class Option {
  const Option(this.value, this.label);
  final Object value;
  final String label;
}

class Building {
  Building.fromJson(Map<String, dynamic> j)
      : id = toInt(j['v2_building_id']),
        name = '${j['property_name'] ?? '-'}',
        company = '${j['property_company_name'] ?? '-'}',
        type = '${j['building_name'] ?? ''}',
        area = '${j['area_name'] ?? ''}',
        listing = '${j['listing_type_label'] ?? ''}',
        business = '${j['property_business_type_label'] ?? ''}',
        available = toInt(j['available_units']),
        total = toInt(j['total_no_units']),
        inchargeCount = toInt(j['incharge_count']),
        reviewState = '${j['review_state'] ?? 'unverified'}',
        ticket = j['open_ticket_code']?.toString();

  final int id, available, total;
  final String name, company, type, area, listing, business, reviewState;
  final String? ticket;
  int inchargeCount;
}

class Incharge {
  Incharge.fromJson(Map<String, dynamic> j)
      : id = toInt(j['v2_building_contact_detail_id']),
        role = '${j['contact_detail_label'] ?? ''}',
        name = '${j['contact_name'] ?? ''}',
        phone = '${j['country_code'] ?? ''} ${j['phone_no'] ?? ''}',
        comment = '${j['comment'] ?? ''}';

  final int id;
  final String role, name, phone, comment;
}