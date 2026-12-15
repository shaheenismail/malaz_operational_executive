import 'package:property_operation_executive_app/screens/global_constants.dart';
import '../models/global_enquiry_model.dart';
import '../services/global_service.dart';
import 'building_provider.dart'; // SafeNotifier

/// Enquiry list, summary counts and filters. Lives in MainShell so the
/// More tab can show the pending badge.
class GlobalEnquiryProvider extends SafeNotifier {
  GlobalEnquiryProvider(this._service);
  final GlobalService _service;

  final List<EnquiryRow> items = [];
  EnquirySummary summary = const EnquirySummary();
  String status = GlobalConstants.defaultEnquiryStatus;
  String enquirerType = ''; // '' = all
  String search = '';
  bool loading = false;
  bool hasMore = false;
  int page = 1;
  int _request = 0;

  int get pendingBadge => summary.pending;

  Future<void> loadSummary() async {
    try {
      summary = await _service.enquirySummary();
      notifyListeners();
    } catch (_) {
      // The badge is optional; the list shows its own errors.
    }
  }

  Future<void> refresh() async {
    await Future.wait([_load(reset: true), loadSummary()]);
  }

  Future<void> loadMore() async {
    if (!loading && hasMore) await _load(reset: false);
  }

  Future<void> setStatus(String value) {
    if (value == status) return Future.value();
    status = value;
    return _reload();
  }

  Future<void> setEnquirerType(String value) {
    if (value == enquirerType) return Future.value();
    enquirerType = value;
    return _reload();
  }

  Future<void> setSearch(String value) {
    if (value.trim() == search) return Future.value();
    search = value.trim();
    return _reload();
  }

  Future<void> _reload() {
    items.clear();
    hasMore = false;
    return _load(reset: true);
  }

  Future<void> _load({required bool reset}) async {
    final request = ++_request;
    final nextPage = reset ? 1 : page + 1;
    loading = true;
    error = null;
    notifyListeners();
    try {
      final res = await _service.enquiryList(
        status: status,
        enquirerType: enquirerType,
        search: search,
        page: nextPage,
        pageSize: GlobalConstants.enquiryPageSize,
      );
      if (request != _request) return;
      if (reset) items.clear();
      final known = items.map((e) => e.id).toSet();
      final fresh = res.items.where((e) => known.add(e.id)).toList();
      items.addAll(fresh);
      page = nextPage;
      // No new rows means the server has nothing more to give.
      hasMore = res.hasMore && fresh.isNotEmpty;
    } catch (e) {
      if (request != _request) return;
      error = '$e';
    }
    loading = false;
    notifyListeners();
  }
}

/// One enquiry with its notes, contacts and chat.
class GlobalEnquiryDetailProvider extends SafeNotifier {
  GlobalEnquiryDetailProvider(this._service, this.id);
  final GlobalService _service;
  final int id;

  EnquiryDetail? detail;
  bool loading = true;

  /// Name of the running action ('status', 'save', 'note', ...), or null.
  String? busy;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      loading = true;
      notifyListeners();
    }
    error = null;
    try {
      detail = await _service.enquiryDetail(id);
    } catch (e) {
      if (detail == null) error = '$e';
    }
    loading = false;
    notifyListeners();
  }

  /// Runs [action], reloads the enquiry and returns an error message or null.
  Future<String?> _run(String key, Future<void> Function() action) async {
    busy = key;
    notifyListeners();
    try {
      await action();
      detail = await _service.enquiryDetail(id);
      return null;
    } catch (e) {
      return '$e';
    } finally {
      busy = null;
      notifyListeners();
    }
  }

  Future<String?> setStatus(String status) =>
      _run('status', () => _service.setEnquiryStatus(id, status));

  Future<String?> saveListing() =>
      _run('save', () => _service.saveEnquiryListing(id));

  Future<String?> addNote(String visibility, String text) =>
      _run('note-$visibility', () => _service.saveNote(id, visibility, text));

  Future<String?> deleteNote(int noteId) =>
      _run('note-delete', () => _service.deleteNote(id, noteId));

  Future<String?> saveContact({
    required String name,
    required String date,
    required String phone,
    required String notes,
  }) =>
      _run(
          'contact',
          () => _service.saveContact(id,
              name: name, date: date, phone: phone, notes: notes));

  Future<String?> deleteContact(int contactId) =>
      _run('contact-delete', () => _service.deleteContact(id, contactId));

  Future<String?> sendChat(String message) =>
      _run('chat', () => _service.sendChat(id, message));
}