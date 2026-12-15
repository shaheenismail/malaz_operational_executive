import 'building_model.dart';

const _months = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];

String _s(dynamic v) => v == null ? '' : '$v'.trim();

String _join(List<dynamic> parts, [String sep = ' ']) =>
    parts.map(_s).where((e) => e.isNotEmpty).join(sep);

/// "2026-12-11" -> "11 Dec 2026". Empty for null and the 1970 placeholder.
String fmtDate(dynamic v) {
  final s = _s(v);
  if (s.isEmpty || s.startsWith('1970')) return '';
  final p = s.split('-');
  if (p.length != 3) return s;
  final month = int.tryParse(p[1]) ?? 0;
  final day = int.tryParse(p[2]);
  if (month < 1 || month > 12 || day == null) return s;
  return '$day ${_months[month - 1]} ${p[0]}';
}

/// "11:45:00" -> "11:45".
String fmtTime(dynamic v) {
  final s = _s(v);
  return s.length >= 5 ? s.substring(0, 5) : s;
}

String _range(String a, String b) =>
    a.isEmpty ? '' : (b.isEmpty ? a : '$a – $b');

String _slot(dynamic date, dynamic from, dynamic to) {
  final d = fmtDate(date);
  if (d.isEmpty) return '';
  final t = _range(fmtTime(from), fmtTime(to));
  return t.isEmpty ? d : '$d, $t';
}

String _dateTime(dynamic date, dynamic time) {
  final d = fmtDate(date);
  if (d.isEmpty) return '';
  final t = fmtTime(time);
  return t.isEmpty ? d : '$d $t';
}

String _phone(dynamic code, dynamic number) {
  final c = _s(code);
  final n = _s(number);
  if (n.isEmpty) return '';
  if (c.isEmpty) return n;
  return '${c.startsWith('+') ? c : '+$c'} $n';
}

/// Fields shared by view requests and hold requests.
class RequestBase {
  RequestBase(Map<String, dynamic> j)
      : status = toInt(j['status']),
        statusLabel = _s(j['status_label']),
        requesterType = _s(j['requester_label']),
        requesterName = _s(j['broker_name']),
        requesterCompany = _s(j['broker_company_name']),
        requesterPhone = j['requester_type'] == 'corporate'
            ? _phone(
                j['corporate_user_countrycode'], j['corporate_user_phoneno'])
            : _phone(j['broker_country_code'], j['broker_phone_no']),
        propertyName =
            _s(j['property_name']).isEmpty ? '-' : _s(j['property_name']),
        area = _s(j['area_name']),
        unitType = _s(j['property_type_unit']),
        unitCode = _s(j['unitcode']),
        customerName = _join([j['customer_name'], j['customer_lname']]),
        customerPhone =
            _phone(j['customer_country_code'], j['customer_phoneno']);

  /// 0 = pending, 1 = accepted, 2 = rejected.
  final int status;
  final String statusLabel,
      requesterType,
      requesterName,
      requesterCompany,
      requesterPhone,
      propertyName,
      area,
      unitType,
      unitCode,
      customerName,
      customerPhone;

  bool get isPending => status == 0;

  String get statusText {
    if (statusLabel.isNotEmpty) return statusLabel;
    switch (status) {
      case 1:
        return 'Accepted';
      case 2:
        return 'Rejected';
      default:
        return 'Pending';
    }
  }

  String get requesterText {
    final who = requesterName.isEmpty
        ? requesterType
        : (requesterType.isEmpty
            ? requesterName
            : '$requesterType: $requesterName');
    return requesterCompany.isEmpty || requesterCompany == requesterName
        ? who
        : '$who · $requesterCompany';
  }

  String get subtitle => _join([unitType, area], ' · ');
}

class ViewRequest extends RequestBase {
  ViewRequest.fromJson(Map<String, dynamic> j)
      : id = toInt(j['v2_unit_view_customer_id']),
        code = _s(j['v2_unit_viewcode']),
        requestedOn = fmtDate(j['visit_date']),
        preferred = _slot(j['customer_prefdate'], j['customer_time_from'],
            j['customer_time_to']),
        approved = _slot(
            j['visit_apr_date'], j['visit_start_time'], j['visit_end_time']),
        doorNo = _s(j['door_no']),
        rejectRemark = _s(j['reject_remark']),
        hasDocument = _s(j['customer_doc_url']).isNotEmpty,
        super(j);

  final int id;
  final String code, requestedOn, preferred, approved, doorNo, rejectRemark;
  final bool hasDocument;

  get raw => null;
}

class HoldRequest extends RequestBase {
  HoldRequest.fromJson(Map<String, dynamic> j)
      : id = toInt(j['v2_units_hold_customer_id']),
        code = _s(j['unit_viewcode']),
        holdDate = fmtDate(j['hold_date']),
        requestedHours = _s(j['request_hold_hours']),
        approvedFrom =
            _dateTime(j['approved_start_date'], j['approved_start_time']),
        approvedTo = _dateTime(j['approved_end_date'], j['approved_end_time']),
        approvedHours = _s(j['approved_hold_hours']),
        super(j);

  final int id;
  final String code,
      holdDate,
      requestedHours,
      approvedFrom,
      approvedTo,
      approvedHours;

  String get approvedText {
    if (approvedFrom.isEmpty) return '';
    final hours = approvedHours.isEmpty ? '' : ' ($approvedHours h)';
    return '$approvedFrom → $approvedTo$hours';
  }
}

class RequestSummary {
  const RequestSummary(
      {this.pending = 0, this.accepted = 0, this.rejected = 0, this.total = 0});

  factory RequestSummary.fromJson(dynamic v) {
    final j = v is Map ? v : const {};
    return RequestSummary(
      pending: toInt(j['pending']),
      accepted: toInt(j['accepted']),
      rejected: toInt(j['rejected']),
      total: toInt(j['total']),
    );
  }

  final int pending, accepted, rejected, total;

  int count(String status) {
    switch (status) {
      case 'Pending':
        return pending;
      case 'Accepted':
        return accepted;
      case 'Rejected':
        return rejected;
      default:
        return total;
    }
  }
}

class RequestPage<T> {
  const RequestPage(this.items, this.summary);
  final List<T> items;
  final RequestSummary summary;
}

/// An agent option that remembers its broker company, so the agent list can
/// be narrowed once a company is chosen.
class AgentOption extends Option {
  const AgentOption(super.value, super.label, this.companyId);
  final int companyId;
}

class RequestFilterMeta {
  const RequestFilterMeta({
    this.companies = const [],
    this.brokerCompanies = const [],
    this.agents = const [],
    this.corporateUsers = const [],
  });

  final List<Option> companies, brokerCompanies, corporateUsers;
  final List<AgentOption> agents;
}

class ContractDocument {
  const ContractDocument(this.label, this.url);
  final String label, url;
  bool get uploaded => url.isNotEmpty;
}

class ContractApplication {
  ContractApplication.fromJson(Map<String, dynamic> j)
      : id = toInt(j['contract_apply_id']),
        status = toInt(j['application_status']),
        statusLabel = _s(j['status_label']),
        applyDate = fmtDate(j['apply_date']),
        brokerCompany = _s(j['broker_company_name']).isEmpty
            ? '-'
            : _s(j['broker_company_name']),
        brokerEmail = _s(j['broker_company_email']),
        brokerPhone = _phone(
            j['broker_company_countrycode'], j['broker_company_phoneno']),
        brokerLocation = _s(j['broker_company_location']),
        propertyCompany = _s(j['property_company_name']),
        remarks = _s(j['remarks']),
        documents = _docs(j['documents']),
        documentsUploaded = toInt(j['documents_uploaded']),
        documentsRequired = toInt(j['documents_required']),
        contractPdfUrl = _s(j['contract_pdf_url']),
        contractActive =
            j['contract_active'] == true || '${j['contract_active']}' == '1',
        liveContract = _range(fmtDate(j['live_contract_start_date']),
            fmtDate(j['live_contract_end_date']));

  static List<ContractDocument> _docs(dynamic v) => v is List
      ? [
          for (final e in v)
            if (e is Map) ContractDocument(_s(e['label']), _s(e['url'])),
        ]
      : const [];

  final int id, status, documentsUploaded, documentsRequired;
  final String statusLabel,
      applyDate,
      brokerCompany,
      brokerEmail,
      brokerPhone,
      brokerLocation,
      propertyCompany,
      remarks,
      contractPdfUrl,
      liveContract;
  final bool contractActive;
  final List<ContractDocument> documents;

  /// 0 = pending, 1 = accepted, 2 = rejected.
  bool get isPending => status == 0;

  String get statusText {
    if (statusLabel.isNotEmpty) return statusLabel;
    switch (status) {
      case 1:
        return 'Accepted';
      case 2:
        return 'Rejected';
      default:
        return 'Pending';
    }
  }
}