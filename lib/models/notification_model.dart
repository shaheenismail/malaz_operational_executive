import 'building_model.dart' show toInt;

// ---------------------------------------------------------------------------
// Small parsing helpers (private to this file).
// ---------------------------------------------------------------------------

String _s(dynamic v) => v == null ? '' : '$v'.trim();

bool _bool(dynamic v) =>
    v == true || '$v' == '1' || '$v'.toLowerCase() == 'true';

List<Map<String, dynamic>> _maps(dynamic v) => v is List
    ? [
        for (final e in v)
          if (e is Map) Map<String, dynamic>.from(e),
      ]
    : <Map<String, dynamic>>[];

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// "2026-12-12 10:30:00" -> "12 Dec 2026, 10:30". Falls back to the raw text.
String formatWhen(dynamic v) {
  final raw = _s(v);
  if (raw.isEmpty) return '—';
  final d = DateTime.tryParse(raw)?.toLocal();
  if (d == null) return raw;
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.day} ${_months[d.month - 1]} ${d.year}, '
      '${two(d.hour)}:${two(d.minute)}';
}

String _plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : (many ?? '${one}s')}';

// ---------------------------------------------------------------------------
// Channels
// ---------------------------------------------------------------------------

enum NotifChannel {
  whatsapp('whatsapp', 'WhatsApp'),
  fcm('fcm', 'Push'),
  email('email', 'Email');

  const NotifChannel(this.key, this.label);

  /// Value sent to the API.
  final String key;
  final String label;

  static String labelFor(String key) {
    final k = key.trim().toLowerCase();
    for (final c in values) {
      if (c.key == k) return c.label;
    }
    return key.trim().isEmpty ? '—' : key.trim();
  }
}

// ---------------------------------------------------------------------------
// Manual WhatsApp contacts (typed in by the executive)
// ---------------------------------------------------------------------------

class ManualContact {
  const ManualContact({
    required this.id,
    this.name = '',
    this.countryCode = '+974',
    this.phoneNo = '',
  });

  factory ManualContact.blank() => ManualContact(id: _nextId());

  static int _seq = 0;
  static String _nextId() =>
      '${DateTime.now().microsecondsSinceEpoch}-${_seq++}';

  /// Local id only, never sent to the server.
  final String id;
  final String name, countryCode, phoneNo;

  ManualContact copyWith({
    String? name,
    String? countryCode,
    String? phoneNo,
  }) => ManualContact(
    id: id,
    name: name ?? this.name,
    countryCode: countryCode ?? this.countryCode,
    phoneNo: phoneNo ?? this.phoneNo,
  );

  /// Same rule as the web portal: a number needs at least 6 characters.
  bool get isValid => phoneNo.trim().length >= 6;

  Map<String, dynamic> toJson() {
    var code = countryCode.trim();
    if (code.isEmpty) code = '+974';
    if (!code.startsWith('+')) code = '+$code';
    return {
      'name': name.trim(),
      'country_code': code,
      'phone_no': phoneNo.trim(),
    };
  }
}

List<Map<String, dynamic>> manualPayload(Iterable<ManualContact> list) => [
  for (final m in list)
    if (m.isValid) m.toJson(),
];

// ---------------------------------------------------------------------------
// Recipient pickers: POST /notifications/meta
// ---------------------------------------------------------------------------

class BrokerCompanyOpt {
  BrokerCompanyOpt.fromJson(Map<String, dynamic> j)
    : id = toInt(j['broker_company_id']),
      name = _s(j['name']),
      email = _s(j['email']),
      phone = _s(j['phone']),
      agentCount = toInt(j['agent_count']);

  final int id, agentCount;
  final String name, email, phone;
}

class BrokerAgentOpt {
  BrokerAgentOpt.fromJson(Map<String, dynamic> j)
    : id = toInt(j['broker_agent_id']),
      name = _s(j['name']),
      email = _s(j['email']),
      phone = _s(j['phone']),
      hasFcm = _bool(j['has_fcm']),
      companyId = toInt(j['broker_company_id']),
      companyName = _s(j['company_name']);

  final int id, companyId;
  final String name, email, phone, companyName;
  final bool hasFcm;

  String get label => companyName.isEmpty ? name : '$name · $companyName';
}

class PropertyCompanyOpt {
  PropertyCompanyOpt.fromJson(Map<String, dynamic> j)
    : id = toInt(j['property_company_id']),
      name = _s(j['property_company_name']);

  final int id;
  final String name;
}

class NotificationMeta {
  const NotificationMeta({
    this.companies = const [],
    this.agents = const [],
    this.propertyCompanies = const [],
  });

  factory NotificationMeta.fromJson(Map<String, dynamic> j) => NotificationMeta(
    companies: [
      for (final e in _maps(j['companies'])) BrokerCompanyOpt.fromJson(e),
    ],
    agents: [for (final e in _maps(j['agents'])) BrokerAgentOpt.fromJson(e)],
    propertyCompanies: [
      for (final e in _maps(j['property_companies']))
        PropertyCompanyOpt.fromJson(e),
    ],
  );

  final List<BrokerCompanyOpt> companies;
  final List<BrokerAgentOpt> agents;
  final List<PropertyCompanyOpt> propertyCompanies;

  /// (value, label) pairs for the shared SelectRow picker.
  List<(String, String)> get companyOptions => [
    for (final c in companies) ('${c.id}', c.name),
  ];

  List<(String, String)> get agentOptions => [
    for (final a in agents) ('${a.id}', a.label),
  ];

  int get agentsWithPush => agents.where((a) => a.hasFcm).length;
}

// ---------------------------------------------------------------------------
// Unit changes (availability digest)
// ---------------------------------------------------------------------------

/// POST /notifications/availability/pending
class PendingChange {
  PendingChange.fromJson(Map<String, dynamic> j)
    : id = toInt(j['property_company_id']),
      name = _s(j['property_company_name']),
      total = toInt(j['total']),
      inserts = toInt(j['inserts']),
      updates = toInt(j['updates']),
      deletes = toInt(j['deletes']),
      unitChanges = toInt(j['unit_changes']),
      lastChange = _s(j['last_change']),
      recipientCount = toInt(j['recipient_count']),
      brokerCompanyCount = toInt(j['broker_company_count']),
      availableUnits = toInt(j['available_units']);

  final int id,
      total,
      inserts,
      updates,
      deletes,
      unitChanges,
      recipientCount,
      brokerCompanyCount,
      availableUnits;
  final String name, lastChange;

  String get changesLine =>
      '${_plural(total, 'change')} · Added $inserts · Updated $updates · Removed $deletes';

  String get reachLine =>
      '${_plural(recipientCount, 'recipient')} · ${_plural(brokerCompanyCount, 'broker company', 'broker companies')} · ${_plural(availableUnits, 'available unit')}';
}

/// A contracted WhatsApp contact returned by the availability preview.
class ContractRecipient {
  ContractRecipient.fromJson(Map<String, dynamic> j)
    : type = _s(j['recipient_type']),
      brokerCompanyId = toInt(j['broker_company_id']),
      brokerAgentId = toInt(j['broker_agent_id']),
      name = _s(j['recipient_name']),
      brokerCompanyName = _s(j['broker_company_name']),
      phone = _s(j['phone']);

  final String type, name, brokerCompanyName, phone;
  final int brokerCompanyId, brokerAgentId;

  bool get isCompany => type == 'broker_company';
  bool get isAgent => type == 'broker_agent' && brokerAgentId != 0;
}

/// POST /notifications/availability/preview
class AvailabilityPreview {
  AvailabilityPreview.fromJson(Map<String, dynamic> j)
    : messageFull = _s(j['message_full']),
      messageShort = _s(j['message_short']),
      recipients = [
        for (final e in _maps(j['recipients'])) ContractRecipient.fromJson(e),
      ],
      pclIds = [
        if (j['pcl_ids'] is List)
          for (final e in j['pcl_ids'] as List)
            if (int.tryParse('$e') != null) int.parse('$e'),
      ];

  final String messageFull, messageShort;
  final List<ContractRecipient> recipients;
  final List<int> pclIds;

  List<(String, String)> get companyOptions {
    final seen = <int, String>{};
    for (final r in recipients) {
      if (!r.isCompany) continue;
      final label = r.name.isNotEmpty
          ? r.name
          : (r.brokerCompanyName.isNotEmpty
                ? r.brokerCompanyName
                : 'Company #${r.brokerCompanyId}');
      seen[r.brokerCompanyId] = label;
    }
    return [for (final e in seen.entries) ('${e.key}', e.value)];
  }

  List<(String, String)> get agentOptions => [
    for (final r in recipients)
      if (r.isAgent)
        (
          '${r.brokerAgentId}',
          r.brokerCompanyName.isEmpty
              ? r.name
              : '${r.name} · ${r.brokerCompanyName}',
        ),
  ];

  Set<String> get allCompanyIds => {for (final o in companyOptions) o.$1};
  Set<String> get allAgentIds => {for (final o in agentOptions) o.$1};
}

/// POST /notifications/availability/send
class AvailabilitySendRequest {
  const AvailabilitySendRequest({
    required this.propertyCompanyId,
    required this.pclIds,
    required this.variant,
    required this.messageBody,
    required this.brokerCompanyIds,
    required this.brokerAgentIds,
    required this.includeCompanyAgents,
    required this.manualRecipients,
  });

  final int propertyCompanyId;
  final List<int> pclIds, brokerCompanyIds, brokerAgentIds;
  final String variant, messageBody;
  final bool includeCompanyAgents;
  final List<ManualContact> manualRecipients;

  Map<String, dynamic> toJson() => {
    'property_company_id': propertyCompanyId,
    'pcl_ids': pclIds,
    'variant': variant,
    'message_body': messageBody,
    'broker_company_ids': brokerCompanyIds,
    'broker_agent_ids': brokerAgentIds,
    'include_company_agents': includeCompanyAgents,
    'manual_recipients': manualPayload(manualRecipients),
  };
}

/// One row of POST /notifications/availability/history
class Broadcast {
  Broadcast.fromJson(Map<String, dynamic> j)
    : id = toInt(j['broadcast_id']),
      propertyCompany = _s(j['property_company_name']),
      changeCount = toInt(j['change_count']),
      recipientCount = toInt(j['recipient_count']),
      status = _s(j['status']),
      createdAt = formatWhen(j['created_at']);

  final int id, changeCount, recipientCount;
  final String propertyCompany, status, createdAt;

  bool get canResume => canResumeStatus(status);
}

// ---------------------------------------------------------------------------
// Custom notifications
// ---------------------------------------------------------------------------

/// Body shared by /notifications/custom/preview and /custom/send.
class CustomNotificationRequest {
  const CustomNotificationRequest({
    required this.audienceCompanies,
    required this.audienceAgents,
    required this.includeCompanyAgents,
    required this.brokerCompanyIds,
    required this.brokerAgentIds,
    required this.manualRecipients,
    required this.channels,
    required this.title,
    required this.message,
  });

  final bool audienceCompanies, audienceAgents, includeCompanyAgents;
  final List<int> brokerCompanyIds, brokerAgentIds;
  final List<ManualContact> manualRecipients;
  final List<NotifChannel> channels;
  final String title, message;

  Map<String, dynamic> toJson() => {
    'audience_companies': audienceCompanies,
    'audience_agents': audienceAgents,
    'include_company_agents': includeCompanyAgents,
    'broker_company_ids': brokerCompanyIds,
    'broker_agent_ids': brokerAgentIds,
    'manual_recipients': manualPayload(manualRecipients),
    'channels': [for (final c in channels) c.key],
    'title': title,
    'message': message,
  };
}

class ChannelReach {
  const ChannelReach({this.reachable = 0, this.skipped = 0});
  final int reachable, skipped;
}

/// Result of POST /notifications/custom/preview
class CustomPreview {
  CustomPreview.fromJson(Map<String, dynamic> j, {required int manualFallback})
    : recipientCount = toInt(j['recipient_count']),
      companies = toInt(j['companies']),
      agents = toInt(j['agents']),
      manual = toInt(j['manual']) > 0 ? toInt(j['manual']) : manualFallback,
      channels = _channels(j['channels']);

  static Map<String, ChannelReach> _channels(dynamic v) {
    if (v is! Map) return {};
    final out = <String, ChannelReach>{};
    v.forEach((key, value) {
      if (value is Map) {
        out['$key'] = ChannelReach(
          reachable: toInt(value['reachable']),
          skipped: toInt(value['skipped']),
        );
      }
    });
    return out;
  }

  final int recipientCount, companies, agents, manual;
  final Map<String, ChannelReach> channels;
}

/// One row of POST /notifications/custom/campaigns
class Campaign {
  Campaign.fromJson(Map<String, dynamic> j)
    : id = toInt(j['campaign_id']),
      title = _s(j['title']),
      channelKeys = _s(j['channels']),
      status = _s(j['status']),
      totalDeliveries = toInt(j['total_deliveries']),
      sent = toInt(j['sent_count']),
      failed = toInt(j['failed_count']),
      createdAt = formatWhen(j['created_at']);

  final int id, totalDeliveries, sent, failed;
  final String title, channelKeys, status, createdAt;

  /// "whatsapp,fcm" -> "WhatsApp · Push".
  String get channelsText {
    final parts = channelKeys
        .split(RegExp(r'[,\s|]+'))
        .where((e) => e.trim().isNotEmpty)
        .map(NotifChannel.labelFor)
        .toList();
    return parts.isEmpty ? '—' : parts.join(' · ');
  }

  bool get canResume => canResumeStatus(status);
}

// ---------------------------------------------------------------------------
// Sending progress (shared by both flows)
// ---------------------------------------------------------------------------

/// A broadcast or campaign that is still being delivered can be resumed.
bool canResumeStatus(String status) {
  final s = status.trim().toLowerCase();
  return s == 'processing' || s == 'partial';
}

/// Returned by the send endpoints: the id to process, plus a message.
class SendTicket {
  const SendTicket({
    required this.id,
    required this.message,
    this.recipientCount = 0,
  });
  final int id, recipientCount;
  final String message;
}

/// One step of /process. The app calls it repeatedly until [done].
class ProcessProgress {
  ProcessProgress.fromJson(Map<String, dynamic> j)
    : done = _bool(j['done']),
      sent = toInt(j['sent']),
      failed = toInt(j['failed']),
      pending = toInt(j['pending']),
      status = _s(j['status']);

  final bool done;
  final int sent, failed, pending;
  final String status;
}