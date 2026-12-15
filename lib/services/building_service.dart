import '../core/api_constants.dart';
import '../core/dio_client.dart';
import '../models/building_model.dart';

class BuildingService {
  BuildingService(this._client);
  final DioClient _client;

  List<Map<String, dynamic>> _maps(dynamic v) => v is List
      ? v.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : [];

  List<Option> _options(dynamic v, String id, String label) =>
      _maps(v).map((e) => Option(e[id] as Object, '${e[label]}')).toList();

  Future<({List<Building> items, int total, bool hasMore})> list(
      Map<String, dynamic> body) async {
    final json = await _client.post(ApiConstants.buildings, body);
    return (
      items: _maps(json['data']).map(Building.fromJson).toList(),
      total: toInt(json['total']),
      hasMore: json['has_more'] == true,
    );
  }

  Future<Map<String, List<Option>>> filterMeta() async {
    final json = await _client.post(ApiConstants.filterMeta, {
      'property_business_type': 'All',
      'zone': 'All',
      'country_master_id': [ApiConstants.countryId],
    });
    final d = json['data'] as Map? ?? {};
    return {
      'building_type_id':
          _options(d['building_types'], 'building_type_id', 'building_name'),
      'area_id': _options(d['areas'], 'area_id', 'area_name'),
      'street': [for (final s in d['streets'] as List? ?? []) Option('$s', '$s')],
      'zone': [for (final z in d['zones'] as List? ?? []) Option('$z', '$z')],
      'v2_property_type_unit_id': _options(d['property_type_units'],
          'v2_property_type_unit_id', 'type_name'),
    };
  }

  Future<List<Option>> companies() async => _options(
      (await _client.get(ApiConstants.companies))['data'],
      'property_company_in_userid',
      'user_name');

  Future<List<Option>> countryCodes() async => [
        for (final c
            in _maps((await _client.get(ApiConstants.countries))['data']))
          if (toInt(c['phonecode']) > 0)
            Option('+${c['phonecode']}', '${c['name']} (+${c['phonecode']})'),
      ];

  Future<List<Option>> contactRoles() async => _options(
      (await _client.get(ApiConstants.contactRoles))['data'],
      'v2_contact_detail_id',
      'contact_detail_label');

  Future<List<Incharge>> incharges(int buildingId) async {
    final json = await _client
        .post(ApiConstants.incharges, {'v2_building_id': buildingId});
    return _maps(json['data']).map(Incharge.fromJson).toList();
  }

  Future<void> saveIncharge(Map<String, dynamic> data) =>
      _client.post(ApiConstants.inchargeSave, {'inchargeData': data});

  Future<void> deleteIncharge(int buildingId, int id) => _client.post(
      ApiConstants.inchargeDelete,
      {'v2_building_id': buildingId, 'v2_building_contact_detail_id': id});
}