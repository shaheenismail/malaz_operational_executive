import 'dart:async';
import 'package:flutter/material.dart';
import '../core/api_constants.dart';
import '../core/dio_client.dart';

typedef Opt = (String, String); // (value, label)
typedef Json = Map<String, dynamic>;

List<Json> maps(dynamic v) =>
    v is List ? v.whereType<Map>().map(Json.from).toList() : [];
List<Opt> opts(dynamic v, [String id = 'value', String label = 'label']) =>
    [for (final e in maps(v)) ('${e[id]}', '${e[label]}')];
bool truthy(dynamic v) => v == true || '$v' == '1';
String assetUrl(String p) => p.startsWith('http')
    ? p
    : '${ApiConstants.baseUrl.replaceAll(RegExp(r'/api-poe/?$'), '')}/${p.replaceFirst(RegExp(r'^/'), '')}';

class AvailabilityController extends ChangeNotifier {
  AvailabilityController(this.api, {required this.manual}) {
    loadMeta();
    loadHistory();
  }
  final DioClient api;
  final bool manual;

  final name = TextEditingController();
  final code = TextEditingController(text: '+974');
  final phone = TextEditingController();
  final search = TextEditingController();
  final ranges = {
    for (final k in ['min_price', 'max_price', 'min_size', 'max_size'])
      k: TextEditingController()
  };

  Json catalog = {}, inventory = {}, filter = _defaults();
  List<Json> columns = [], history = [];
  List<Opt> brokers = [], agents = [], companies = [];
  String broker = '';
  Set<String> agentIds = {}, companyIds = {};
  String? error, scope, lastPdf;
  Json? preview;
  int historyTotal = 0;
  bool whatsapp = false, loading = true, counting = false, busy = false;
  Timer? _timer;
  int _previewRun = 0, _optionsRun = 0, _inventoryRun = 0;
  bool _dead = false;

  static Json _defaults() => {
        for (final k in ['listing_type', 'property_business_type', 'building_type_id',
          'v2_building_id', 'v2_property_type_unit_id', 'furnishing_status',
          'balcony_available', 'kahramaa_included']) k: 'All',
        'country_master_id': <String>['${ApiConstants.countryId}'],
        'location': <String>[], 'bathRoomsData': <String>[], 'amenities': <String>[],
        'group_by': 'none', 'sort_by': 'v2_unit_id|desc',
      };

  bool get enabled => manual || broker.isNotEmpty;
  Json get _filterBody => {
        ...filter,
        for (final e in ranges.entries) e.key: e.value.text.trim(),
        'searchQuery': search.text.trim(),
        'property_company_ids': _ints(companyIds),
      };
  List<int> _ints(Iterable<String> v) => v.map(int.parse).toList();

  @override
  void notifyListeners() {
    if (!_dead) super.notifyListeners();
  }

  @override
  void dispose() {
    _dead = true;
    _timer?.cancel();
    for (final c in [name, code, phone, search, ...ranges.values]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> loadMeta() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      final d = Json.from((await api.post(ApiConstants.availabilityMeta, {}))['data'] as Map);
      catalog = Json.from(d['filters'] as Map? ?? {});
      for (final k in ['group_by', 'sort_by']) {
        if (maps(d[k]).isNotEmpty) catalog[k] = d[k];
      }
      columns = [for (final c in maps(d['columns'])) {...c, 'selected': truthy(c['selected'])}];
      brokers = opts(d['broker_companies'], 'broker_company_id', 'broker_company_name');
      if (manual) {
        companies = opts(d['property_companies'], 'property_company_id', 'property_company_name');
      }
    } catch (e) {
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  Future<void> setBroker(String id) async {
    broker = id;
    agentIds = {};
    companyIds = {};
    agents = [];
    companies = [];
    lastPdf = null;
    error = null;
    final run = ++_optionsRun;
    changed(inventoryToo: true);
    try {
      final res = await api.post(ApiConstants.availabilityOptions, {'broker_company_id': int.parse(id)});
      if (run != _optionsRun) return;
      final d = res['data'] as Map;
      agents = opts(d['broker_agents'], 'broker_agent_id', 'broker_name');
      companies = opts(d['property_companies'], 'property_company_id', 'property_company_name');
      scope = '${d['property_company_scope']}';
    } catch (e) {
      error = '$e';
    }
    notifyListeners();
  }

  /// Call after any filter change: refreshes the unit count (debounced).
  void changed({bool inventoryToo = false}) {
    if (inventoryToo) _loadInventory();
    _timer?.cancel();
    final run = ++_previewRun;
    preview = null;
    counting = companyIds.isNotEmpty;
    notifyListeners();
    if (!counting) return;
    _timer = Timer(const Duration(milliseconds: 400), () async {
      try {
        final res = await api.post(ApiConstants.availabilityPreview,
            {'property_company_ids': _ints(companyIds), 'Filter': _filterBody});
        if (run != _previewRun) return;
        preview = Json.from(res['data'] as Map);
      } catch (e) {
        if (run != _previewRun) return;
        error = '$e';
      }
      counting = false;
      notifyListeners();
    });
  }

  Future<void> _loadInventory() async {
    final run = ++_inventoryRun;
    inventory = {};
    if (companyIds.isEmpty) return;
    try {
      final res = await api.post(ApiConstants.availabilityFilterOptions, {
        'property_company_ids': _ints(companyIds),
        'property_business_type': filter['property_business_type'],
      });
      if (run != _inventoryRun) return;
      inventory = Json.from(res['data'] as Map);
      notifyListeners();
    } catch (_) {}
  }

  void set(String key, dynamic value) {
    filter[key] = value;
    final business = key == 'property_business_type';
    if (business) {
      for (final k in ['building_type_id', 'v2_building_id', 'v2_property_type_unit_id']) {
        filter[k] = 'All';
      }
    }
    if (key == 'country_master_id') {
      final allowed = areas.map((a) => a.$1).toSet();
      filter['location'] = (filter['location'] as List<String>).where(allowed.contains).toList();
    }
    changed(inventoryToo: business);
  }

  List<Opt> get areas => [
        for (final a in maps(catalog['areas']))
          if ((filter['country_master_id'] as List).isEmpty ||
              a['country_master_id'] == null ||
              (filter['country_master_id'] as List).contains('${a['country_master_id']}'))
            ('${a['area_id'] ?? a['value']}', '${a['area_name'] ?? a['label']}')
      ];
  List<Opt> get countries => [
        for (final c in maps(catalog['countries']))
          ('${c['country_master_id'] ?? c['value']}', '${c['name'] ?? c['label']}')
      ];

  void resetFilters() {
    filter = _defaults();
    search.clear();
    for (final c in ranges.values) {
      c.clear();
    }
    changed(inventoryToo: true);
  }

  String? get blocker {
    if (!enabled) return 'Choose a broker company';
    if (manual && name.text.trim().isEmpty) return 'Enter the recipient name';
    if (manual && phone.text.trim().isEmpty) return 'Enter the WhatsApp number';
    if (companyIds.isEmpty) return 'Choose a property company';
    if (!columns.any((c) => c['selected'] == true)) return 'Select a PDF column';
    return null;
  }

  /// Returns a success summary, or null on failure (see [error]).
  Future<String?> generate() async {
    busy = true;
    error = null;
    notifyListeners();
    String? summary;
    try {
      final res = await api.post(ApiConstants.availabilityGenerate, {
        'share_mode': manual ? 'manual' : 'broker',
        if (manual) ...{
          'recipient_name': name.text.trim(),
          'recipient_country_code': code.text.trim().isEmpty ? '+974' : code.text.trim(),
          'recipient_phone_no': phone.text.trim(),
        } else ...{
          'broker_company_id': int.parse(broker),
          'broker_agent_ids': _ints(agentIds),
        },
        'property_company_ids': _ints(companyIds),
        'columns': [
          for (final c in columns)
            if (c['selected'] == true) {'name': c['name'], 'label': c['label']}
        ],
        'Filter': _filterBody,
        'send_whatsapp': whatsapp,
      });
      if (res['pdf_url'] == null) throw ApiException('${res['message'] ?? 'Generate failed'}');
      lastPdf = assetUrl('${res['pdf_url']}');
      summary = '${res['unit_count'] ?? 0} units${truthy(res['truncated']) ? ' (capped)' : ''}';
      if (whatsapp) {
        summary += '\nWhatsApp: ${res['whatsapp_ok_count'] ?? 0} sent, ${res['whatsapp_fail_count'] ?? 0} failed';
        final errors = maps(res['whatsapp']).map((w) => w['error']).nonNulls;
        if (errors.isNotEmpty) summary += '\n${errors.first}';
      }
      loadHistory();
    } catch (e) {
      error = '$e';
    }
    busy = false;
    notifyListeners();
    return summary;
  }

  Future<void> loadHistory() async {
    try {
      final res = await api.post(ApiConstants.availabilityHistory, {
        'row_start': 0, 'no_of_result': 25, 'share_mode': manual ? 'manual' : 'broker',
      });
      history = maps(res['data']);
      historyTotal = int.tryParse('${res['total']}') ?? history.length;
      notifyListeners();
    } catch (_) {}
  }

  Future<Json> details(dynamic id) async => Json.from((await api.post(
      ApiConstants.availabilityHistoryDetails, {'poe_availability_pdf_send_id': id}))['data'] as Map);
}