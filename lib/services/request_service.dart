import '../core/api_constants.dart';
import '../core/dio_client.dart';
import '../models/building_model.dart';
import '../models/request_model.dart';

class RequestService {
  RequestService(this._client);
  final DioClient _client;

  List<Map<String, dynamic>> _maps(dynamic v) => v is List
      ? v.whereType<Map>().map(Map<String, dynamic>.from).toList()
      : [];

  List<Option> _options(dynamic v, String id, String label) => [
        for (final e in _maps(v))
          if (e[id] != null) Option(e[id] as Object, '${e[label]}'),
      ];

  Future<RequestFilterMeta> _filters(String path) async {
    final json = await _client.post(path, {});
    final d = json['data'] as Map? ?? {};
    return RequestFilterMeta(
      companies:
          _options(d['property_companies'], 'property_company_id',
              'property_company_name'),
      brokerCompanies: _options(
          d['broker_companies'], 'broker_company_id', 'broker_company_name'),
      agents: [
        for (final e in _maps(d['broker_agents']))
          if (e['broker_agent_id'] != null)
            AgentOption(e['broker_agent_id'] as Object, '${e['broker_name']}',
                toInt(e['broker_company_id'])),
      ],
      corporateUsers: [
        for (final e in _maps(d['corporate_users']))
          if (e['corporate_user_id'] != null)
            Option(e['corporate_user_id'] as Object,
                '${e['corporate_user_name']}'),
      ],
    );
  }

  Future<RequestPage<T>> _list<T>(String path, Map<String, dynamic> body,
      T Function(Map<String, dynamic>) parse) async {
    final json = await _client.post(path, body);
    return RequestPage<T>(
      _maps(json['data']).map(parse).toList(),
      RequestSummary.fromJson(json['summary']),
    );
  }

  Future<RequestFilterMeta> viewFilters() => _filters(ApiConstants.viewFilters);

  Future<RequestPage<ViewRequest>> viewList(Map<String, dynamic> body) =>
      _list<ViewRequest>(ApiConstants.viewList, body, ViewRequest.fromJson);

  Future<RequestFilterMeta> holdFilters() => _filters(ApiConstants.holdFilters);

  Future<RequestPage<HoldRequest>> holdList(Map<String, dynamic> body) =>
      _list<HoldRequest>(ApiConstants.holdList, body, HoldRequest.fromJson);

  /// View and hold actions may answer with `status_code` instead of `statuscode`.
  Future<void> _action(String path, Map<String, dynamic> body) async {
    final res = await _client.post(path, body);
    final code = res['statuscode'] ?? res['status_code'];
    if ('$code' != '200') {
      throw ApiException('${res['msg'] ?? res['message'] ?? 'Action failed'}');
    }
  }

  Future<void> viewAction(Map<String, dynamic> body) => _action(ApiConstants.viewAction, body);

  Future<void> holdAction(Map<String, dynamic> body) => _action(ApiConstants.holdAction, body);

  // Contract applications. The backend asks for `contract_apply_id`
  // (its error message says so), not `contract_application_id`.
  Future<RequestFilterMeta> contractFilters() =>
      _filters(ApiConstants.contractFilters);

  Future<RequestPage<ContractApplication>> contractList(
          Map<String, dynamic> body) =>
      _list<ContractApplication>(
          ApiConstants.contractList, body, ContractApplication.fromJson);

  Future<Map<String, dynamic>> contractDetails(int id) async {
    final res = await _client.post(ApiConstants.contractDetails, {'contract_apply_id': id});
    return Map<String, dynamic>.from(res['data'] as Map? ?? {});
  }

  /// [body] holds `action` ("accept" or "reject") and its fields.
  Future<void> contractAction(Map<String, dynamic> body) =>
      _action(ApiConstants.contractAction, body);

  Future<void> contractReset(int id, String remarks) => _action(ApiConstants.contractReset,
      {'contract_apply_id': id, 'remarks': remarks.isEmpty ? null : remarks});
}