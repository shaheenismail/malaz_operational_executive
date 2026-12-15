import 'package:flutter/foundation.dart';
import '../core/api_constants.dart';
import '../models/building_model.dart';
import '../services/building_service.dart';

abstract class SafeNotifier extends ChangeNotifier {
  bool _disposed = false;
  String? error;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  Future<bool> guard(Future<void> Function() action) async {
    try {
      await action();
      return true;
    } catch (e) {
      debugPrint('$e');
      error = '$e';
      return false;
    } finally {
      notifyListeners();
    }
  }
}

class BuildingProvider extends SafeNotifier {
  BuildingProvider(this._service);
  final BuildingService _service;

  final List<Building> items = [];
  Map<String, List<Option>> meta = {};
  Map<String, Option> filters = {};
  String search = '';
  int total = 0;
  bool loading = false;
  bool hasMore = false;
  int _request = 0;

  int get companyCount => meta['property_company_id']?.length ?? 0;

  void init() {
    refresh();
    loadMeta();
  }

  Future<void> loadMeta() async {
    await guard(() async => meta.addAll(await _service.filterMeta()));
    await guard(() async =>
        meta['property_company_id'] = await _service.companies());
  }

  Future<void> refresh() => _load(reset: true);

  Future<void> loadMore() async {
    if (!loading && hasMore) await _load(reset: false);
  }

  Future<void> apply({String? query, Map<String, Option>? selected}) {
    search = query ?? search;
    filters = selected ?? filters;
    items.clear();
    return refresh();
  }

  Future<void> _load({required bool reset}) async {
    final request = ++_request; // ignore replies from older requests
    loading = true;
    error = null;
    notifyListeners();
    dynamic pick(String key) => filters[key]?.value ?? 'All';
    try {
      final page = await _service.list({
        'searchQuery': search,
        for (final key in [
          'listing_type',
          'property_business_type',
          'building_type_id',
          'property_company_id',
          'zone',
          'v2_property_type_unit_id',
          'contract_done',
          'street',
          'contact_details',
          'images',
        ])
          key: pick(key),
        'country_master_id': [ApiConstants.countryId],
        'area_id': [if (filters['area_id'] != null) filters['area_id']!.value],
        'row_start': reset ? 0 : items.length,
        'no_of_result': 50,
      });
      if (request != _request) return;
      if (reset) items.clear();
      items.addAll(page.items);
      total = page.total;
      hasMore = page.hasMore;
    } catch (e) {
      if (request != _request) return;
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  void setInchargeCount(Building b, int count) {
    b.inchargeCount = count;
    notifyListeners();
  }
}

class InchargeProvider extends SafeNotifier {
  InchargeProvider(this.service, this.buildingId, this.onCount);
  final BuildingService service;
  final int buildingId;
  final ValueChanged<int> onCount;

  List<Incharge> items = [];
  bool loading = true;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    final ok = await guard(() async {
      items = await service.incharges(buildingId);
      onCount(items.length);
    });
    loading = false;
    if (ok) error = null;
    notifyListeners();
  }

  Future<bool> delete(int id) async {
    final ok = await guard(() => service.deleteIncharge(buildingId, id));
    if (ok) await load();
    return ok;
  }
}