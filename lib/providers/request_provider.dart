import '../models/building_model.dart';
import '../models/request_model.dart';
import '../services/request_service.dart';
import 'building_provider.dart'; // SafeNotifier

/// Paged list with a status tab and filters. Shared by view and hold requests.
class RequestListProvider<T> extends SafeNotifier {
  RequestListProvider({required this.filtersLoader, required this.pageLoader});

  static const pageSize = 50;
  static const statuses = ['All', 'Pending', 'Accepted', 'Rejected'];

  // Value sent as "status" for each tab. "All" is sent as the string 'All'.
  static const _statusCodes = {'Pending': 0, 'Accepted': 1, 'Rejected': 2};

  final Future<RequestFilterMeta> Function() filtersLoader;
  final Future<RequestPage<T>> Function(Map<String, dynamic> body) pageLoader;

  final List<T> items = [];
  RequestFilterMeta meta = const RequestFilterMeta();
  bool metaLoaded = false;
  RequestSummary summary = const RequestSummary();
  String status = 'All';
  Map<String, Option> filters = {};
  String search = '';
  /// Key the server reads the status tab from (same as the web).
  String get statusKey => 'accept_type';
  int get defaultDays => 30;
  late DateTime from = DateTime.now().subtract(Duration(days: defaultDays));
  DateTime to = DateTime.now();
  bool loading = false;
  bool hasMore = false;
  int _request = 0;

  List<Option> optionsFor(String key, [Map<String, Option>? draft]) {
    switch (key) {
      case 'property_company_id':
        return meta.companies;
      case 'broker_company_id':
        return meta.brokerCompanies;
      case 'requester_type':
        return const [Option('broker', 'Broker'), Option('corporate', 'Corporate')];
      case 'corporate_user_id':
        return meta.corporateUsers;
      case 'broker_agent_id':
        {
          final company = (draft ?? filters)['broker_company_id']?.value;
          return [
            for (final a in meta.agents)
              if (company == null || a.companyId == company) a,
          ];
        }
      default:
        return const [];
    }
  }

  void init() {
    refresh();
    loadMeta();
  }

  Future<void> loadMeta() => guard(() async {
        meta = await filtersLoader();
        metaLoaded = true;
      });

  Future<void> refresh() => _load(reset: true);

  Future<void> loadMore() async {
    if (!loading && hasMore) await _load(reset: false);
  }

  Future<void> setStatus(String value) {
    if (value == status) return Future.value();
    status = value;
    items.clear();
    hasMore = false;
    return refresh();
  }

  Future<void> apply(
      {Map<String, Option>? selected, DateTime? start, DateTime? end, String? query}) {
    filters = selected ?? filters;
    from = start ?? from;
    to = end ?? to;
    search = query ?? search;
    items.clear();
    hasMore = false;
    return refresh();
  }

  Future<void> _load({required bool reset}) async {
    final request = ++_request; // ignore replies from older requests
    loading = true;
    error = null;
    notifyListeners();
    try {
      final page = await pageLoader({
        statusKey: status == 'All' ? 'All' : '${_statusCodes[status]}',
        'from_date': from.toIso8601String().substring(0, 10),
        'to_date': to.toIso8601String().substring(0, 10),
        'searchQuery': search,
        'row_start': reset ? 0 : items.length,
        'no_of_result': pageSize,
        for (final e in filters.entries) e.key: e.value.value,
      });
      if (request != _request) return;
      if (reset) items.clear();
      items.addAll(page.items);
      summary = page.summary;
      hasMore = page.items.isNotEmpty && items.length < page.summary.total;
    } catch (e) {
      if (request != _request) return;
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }
}

/// Adds one-at-a-time actions with a busy flag.
class ActionListProvider<T> extends RequestListProvider<T> {
  ActionListProvider({required super.filtersLoader, required super.pageLoader});

  bool acting = false;

  /// Returns an error message, or null on success.
  Future<String?> run(Future<void> Function() call) async {
    if (acting) return 'Another action is still running.';
    acting = true;
    notifyListeners();
    String? failure;
    try {
      await call();
    } catch (e) {
      failure = '$e';
    }
    acting = false;
    if (failure == null) {
      await refresh();
    } else {
      notifyListeners();
    }
    return failure;
  }
}

class ViewRequestProvider extends ActionListProvider<ViewRequest> {
  ViewRequestProvider(this.service)
      : super(filtersLoader: service.viewFilters, pageLoader: service.viewList);
  final RequestService service;
}

class HoldRequestProvider extends ActionListProvider<HoldRequest> {
  HoldRequestProvider(this.service)
      : super(filtersLoader: service.holdFilters, pageLoader: service.holdList);
  final RequestService service;
}

class ContractApplicationProvider extends ActionListProvider<ContractApplication> {
  ContractApplicationProvider(this.service)
      : super(filtersLoader: service.contractFilters, pageLoader: service.contractList);
  final RequestService service;

  @override
  String get statusKey => 'application_status';
  @override
  int get defaultDays => 365;
}