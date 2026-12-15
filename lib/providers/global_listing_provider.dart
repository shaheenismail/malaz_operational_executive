import 'package:property_operation_executive_app/screens/global_constants.dart';
import '../models/global_listing_model.dart';
import '../services/global_service.dart';
import 'building_provider.dart'; // SafeNotifier

enum GlobalViewMode { grid, list, map }

/// Search, filters and paging for the Global tab.
class GlobalListingProvider extends SafeNotifier {
  GlobalListingProvider(this._service);
  final GlobalService _service;

  GlobalLookups lookups = GlobalLookups.fallback();
  GlobalFilters filters = const GlobalFilters();
  GlobalViewMode view = GlobalViewMode.grid;

  final List<GlobalListing> items = [];
  int total = 0;
  int page = 1;
  bool loading = false;
  bool hasMore = false;
  bool initialised = false;
  int _request = 0;

  Future<void> init() async {
    if (initialised) return;
    initialised = true;
    try {
      lookups = await _service.listingFilters();
      filters = GlobalFilters(country: lookups.defaultCountry);
    } catch (_) {
      // Fallback lookups (Qatar, Buy/Rent...) keep the screen usable.
    }
    notifyListeners();
    await refresh();
  }

  void setView(GlobalViewMode mode) {
    if (mode == view) return;
    view = mode;
    notifyListeners();
  }

  Future<void> refresh() => _load(reset: true);

  Future<void> loadMore() async {
    if (!loading && hasMore) await _load(reset: false);
  }

  Future<void> apply(GlobalFilters next) {
    filters = next;
    return refresh();
  }

  Future<void> setLocation(String value) =>
      apply(filters.copyWith(location: value.trim()));

  Future<void> setTransaction(String value) =>
      apply(filters.copyWith(transaction: value));

  Future<void> setSort(String value) => apply(filters.copyWith(sort: value));

  Future<void> reset() => apply(GlobalFilters(country: lookups.defaultCountry));

  Future<void> _load({required bool reset}) async {
    final request = ++_request; // ignore replies from older requests
    final nextPage = reset ? 1 : page + 1;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _service.searchListings(
          filters.toBody(nextPage, GlobalConstants.listingPageSize));
      if (request != _request) return;
      if (reset) items.clear();
      final known = items.map((e) => e.id).toSet();
      items.addAll(res.items.where((e) => known.add(e.id)));
      page = nextPage;
      total = res.total < items.length ? items.length : res.total;
      hasMore = res.hasMore && res.items.isNotEmpty;
    } catch (e) {
      if (request != _request) return;
      if (reset) {
        items.clear();
        total = 0;
        hasMore = false;
      }
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }
}

/// Full details of one listing. [initial] (from the list) shows instantly.
class GlobalListingDetailProvider extends SafeNotifier {
  GlobalListingDetailProvider(this._service, this.id, {GlobalListing? initial})
      : listing = initial,
        loading = true;

  final GlobalService _service;
  final String id;
  GlobalListing? listing;
  bool loading;

  Future<void> load() async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      listing = await _service.listingDetails(id);
    } catch (e) {
      // Keep the list preview when there is one.
      if (listing == null) error = '$e';
    }
    loading = false;
    notifyListeners();
  }
}