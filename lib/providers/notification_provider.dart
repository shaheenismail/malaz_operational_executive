import 'dart:developer' as dev;

import '../core/dio_client.dart';
import '../models/notification_model.dart';
import '../services/notification_service.dart';
import 'building_provider.dart'; // SafeNotifier

typedef ActionResult = ({bool ok, String message});

typedef _DrainResult = ({
  ProcessProgress? last,
  bool finished,
  String? failure,
});

/// Shared sending logic: queue a send, then call /process until it is done.
abstract class _BatchNotifier extends SafeNotifier {
  /// Live text such as "Broadcast #12: 8 sent · 0 failed · 4 pending".
  String progress = '';

  /// The broadcast/campaign currently being delivered.
  int? activeId;
  bool sending = false;

  bool get busy => sending || activeId != null;

  String friendly(Object e) {
    if (e is ApiException) return e.message;
    dev.log('Notification error', error: e);
    return 'Something went wrong. Try again.';
  }

  Future<_DrainResult> drain(
    int id,
    String label,
    Future<ProcessProgress> Function(int id) step,
  ) async {
    activeId = id;
    progress = '$label #$id: starting…';
    notifyListeners();
    ProcessProgress? last;
    String? failure;
    try {
      // Same safety cap as the web portal.
      for (var i = 0; i < 500; i++) {
        last = await step(id);
        progress =
            '$label #$id: ${last.sent} sent · ${last.failed} failed · '
            '${last.pending} pending';
        notifyListeners();
        if (last.done) break;
        await Future<void>.delayed(const Duration(milliseconds: 250));
      }
    } catch (e) {
      failure = friendly(e);
      progress = '$label #$id paused: $failure';
    } finally {
      activeId = null;
      notifyListeners();
    }
    return (last: last, finished: last?.done ?? false, failure: failure);
  }

  String summarize(_DrainResult r) =>
      'Sent ${r.last?.sent ?? 0} · failed ${r.last?.failed ?? 0}.';

  ActionResult outcome(_DrainResult r, {required String resumeHint}) {
    if (r.failure != null) {
      return (ok: false, message: 'Sending paused: ${r.failure}. $resumeHint');
    }
    if (!r.finished) {
      return (ok: false, message: 'Still sending. $resumeHint');
    }
    return (ok: true, message: summarize(r));
  }
}

// ===========================================================================
// Unit changes
// ===========================================================================

class UnitChangesProvider extends _BatchNotifier {
  UnitChangesProvider(this._service);
  final BrokerNotificationService _service;

  static const resumeHint = 'Resume it from the send history below.';

  List<PendingChange> pending = [];
  List<Broadcast> history = [];
  bool pendingLoading = false, historyLoading = false, previewLoading = false;

  int? selectedId;
  String variant = 'full'; // 'full' | 'short'
  AvailabilityPreview? preview;

  /// The editable WhatsApp text. [messageEpoch] changes whenever the app
  /// replaces it, so the text field knows to reload.
  String message = '';
  int messageEpoch = 0;

  Set<String> companyIds = {}, agentIds = {};
  bool includeCompanyAgents = true;
  List<ManualContact> manuals = [];
  int _previewRun = 0;

  void init() => refresh();

  Future<void> refresh() async {
    await Future.wait([loadPending(), loadHistory()]);
  }

  Future<void> loadPending() async {
    pendingLoading = true;
    error = null;
    notifyListeners();
    try {
      pending = await _service.pending();
    } catch (e) {
      error = friendly(e);
    }
    pendingLoading = false;
    notifyListeners();
  }

  Future<void> loadHistory() async {
    historyLoading = true;
    notifyListeners();
    try {
      history = await _service.broadcasts();
    } catch (e) {
      error ??= friendly(e);
    }
    historyLoading = false;
    notifyListeners();
  }

  // Derived ----------------------------------------------------------------

  PendingChange? get selected {
    for (final p in pending) {
      if (p.id == selectedId) return p;
    }
    return null;
  }

  List<(String, String)> get companyOptions => preview?.companyOptions ?? [];
  List<(String, String)> get agentOptions => preview?.agentOptions ?? [];
  int get contactCount => preview?.recipients.length ?? 0;

  List<ManualContact> get validManuals =>
      manuals.where((m) => m.isValid).toList();

  int get recipientCount =>
      companyIds.length + agentIds.length + validManuals.length;

  String get recipientSummary {
    final parts = <String>[];
    final c = companyIds.length, a = agentIds.length, m = validManuals.length;
    if (c > 0) parts.add('$c ${c == 1 ? 'company' : 'companies'}');
    if (a > 0) parts.add('$a ${a == 1 ? 'agent' : 'agents'}');
    if (m > 0) parts.add('$m manual ${m == 1 ? 'contact' : 'contacts'}');
    return parts.isEmpty ? 'No recipients selected' : parts.join(' · ');
  }

  String? get sendBlocker {
    if (selectedId == null) return 'Select a property company first.';
    if (message.trim().isEmpty) return 'Preview a message before sending.';
    if (recipientCount == 0) {
      return 'Pick broker companies, agents, and/or manual WhatsApp contacts.';
    }
    return null;
  }

  bool get canSend => !busy && !previewLoading && sendBlocker == null;

  // Selection --------------------------------------------------------------

  /// Returns an error message, or null.
  Future<String?> selectCompany(int id) {
    selectedId = id;
    _clearPreview();
    return _loadPreview(id);
  }

  /// Rebuilds the message and re-selects every contracted recipient.
  Future<String?> rebuild() {
    final id = selectedId;
    return id == null ? Future.value(null) : _loadPreview(id);
  }

  Future<String?> _loadPreview(int id) async {
    final run = ++_previewRun;
    previewLoading = true;
    notifyListeners();
    try {
      final result = await _service.availabilityPreview(id);
      if (run != _previewRun) return null;
      preview = result;
      companyIds = result.allCompanyIds;
      agentIds = result.allAgentIds;
      _applyVariant();
      return null;
    } catch (e) {
      if (run != _previewRun) return null;
      _clearPreview();
      return friendly(e);
    } finally {
      if (run == _previewRun) previewLoading = false;
      notifyListeners();
    }
  }

  void _clearPreview() {
    preview = null;
    message = '';
    messageEpoch++;
    companyIds = {};
    agentIds = {};
  }

  void _applyVariant() {
    final p = preview;
    if (p == null) return;
    message = variant == 'short' ? p.messageShort : p.messageFull;
    messageEpoch++;
  }

  void setVariant(String v) {
    if (variant == v) return;
    variant = v;
    _applyVariant();
    notifyListeners();
  }

  void setMessage(String v) {
    final wasEmpty = message.trim().isEmpty;
    message = v;
    if (wasEmpty != v.trim().isEmpty) notifyListeners();
  }

  void setCompanies(Set<String> v) {
    companyIds = v;
    notifyListeners();
  }

  void setAgents(Set<String> v) {
    agentIds = v;
    notifyListeners();
  }

  void setIncludeCompanyAgents(bool v) {
    includeCompanyAgents = v;
    notifyListeners();
  }

  void addManual() {
    manuals = [...manuals, ManualContact.blank()];
    notifyListeners();
  }

  void updateManual(ManualContact c) {
    manuals = [for (final m in manuals) m.id == c.id ? c : m];
    notifyListeners();
  }

  void removeManual(String id) {
    manuals = manuals.where((m) => m.id != id).toList();
    notifyListeners();
  }

  // Sending ----------------------------------------------------------------

  Future<ActionResult> send() async {
    final blocker = sendBlocker;
    if (blocker != null) return (ok: false, message: blocker);
    if (busy) return (ok: false, message: 'Another send is in progress.');
    final id = selectedId!;
    sending = true;
    error = null;
    progress = '';
    notifyListeners();
    try {
      final ticket = await _service.availabilitySend(
        AvailabilitySendRequest(
          propertyCompanyId: id,
          pclIds: preview?.pclIds ?? const [],
          variant: variant,
          messageBody: message,
          brokerCompanyIds: _ids(companyIds),
          brokerAgentIds: _ids(agentIds),
          includeCompanyAgents: includeCompanyAgents,
          manualRecipients: validManuals,
        ),
      );
      final run = await drain(
        ticket.id,
        'Broadcast',
        _service.availabilityProcess,
      );
      await Future.wait([loadHistory(), loadPending()]);
      final result = outcome(run, resumeHint: resumeHint);
      if (result.ok) _resetForm();
      return result;
    } catch (e) {
      return (ok: false, message: friendly(e));
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  Future<ActionResult> resume(int broadcastId) async {
    if (busy) return (ok: false, message: 'Another send is in progress.');
    sending = true;
    notifyListeners();
    try {
      final run = await drain(
        broadcastId,
        'Broadcast',
        _service.availabilityProcess,
      );
      await Future.wait([loadHistory(), loadPending()]);
      return outcome(run, resumeHint: 'Try Resume again.');
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  void _resetForm() {
    _previewRun++;
    selectedId = null;
    _clearPreview();
    manuals = [];
    includeCompanyAgents = true;
  }

  List<int> _ids(Iterable<String> v) => [
    for (final s in v)
      if (int.tryParse(s) != null) int.parse(s),
  ];
}

// ===========================================================================
// Custom notifications
// ===========================================================================

class CustomNotificationProvider extends _BatchNotifier {
  CustomNotificationProvider(this._service);
  final BrokerNotificationService _service;

  static const resumeHint = 'Resume it from the send history below.';

  NotificationMeta meta = const NotificationMeta();
  List<Campaign> campaigns = [];
  bool metaLoading = false, campaignsLoading = false, previewing = false;

  bool audienceCompanies = true,
      audienceAgents = true,
      includeCompanyAgents = true;
  Set<String> companyIds = {}, agentIds = {};
  List<ManualContact> manuals = [];
  Set<NotifChannel> channels = {NotifChannel.whatsapp};
  String title = '', message = '';

  /// Reach estimate. Cleared whenever an input changes, so it never goes stale.
  CustomPreview? preview;

  void init() => refresh();

  Future<void> refresh() async {
    await Future.wait([loadMeta(), loadCampaigns()]);
  }

  Future<void> loadMeta() async {
    metaLoading = true;
    error = null;
    notifyListeners();
    try {
      meta = await _service.meta();
    } catch (e) {
      error = friendly(e);
    }
    metaLoading = false;
    notifyListeners();
  }

  Future<void> loadCampaigns() async {
    campaignsLoading = true;
    notifyListeners();
    try {
      campaigns = await _service.campaigns();
    } catch (e) {
      error ??= friendly(e);
    }
    campaignsLoading = false;
    notifyListeners();
  }

  // Derived ----------------------------------------------------------------

  List<ManualContact> get validManuals =>
      manuals.where((m) => m.isValid).toList();

  bool get hasRecipients =>
      companyIds.isNotEmpty || agentIds.isNotEmpty || validManuals.isNotEmpty;

  String get recipientSummary {
    final parts = <String>[];
    final c = companyIds.length, a = agentIds.length, m = validManuals.length;
    if (c > 0) parts.add('$c ${c == 1 ? 'company' : 'companies'}');
    if (a > 0) parts.add('$a ${a == 1 ? 'agent' : 'agents'}');
    if (m > 0) parts.add('$m manual ${m == 1 ? 'contact' : 'contacts'}');
    return parts.isEmpty ? 'No recipients selected' : parts.join(' · ');
  }

  String get channelSummary => channels.isEmpty
      ? 'No channel'
      : [
          for (final c in NotifChannel.values)
            if (channels.contains(c)) c.label,
        ].join(' + ');

  String? get previewBlocker {
    if (channels.isEmpty) return 'Choose WhatsApp, Push and/or Email.';
    if (!hasRecipients) {
      return 'Pick broker companies, agents, and/or manual WhatsApp contacts.';
    }
    return null;
  }

  String? get sendBlocker {
    if (title.trim().isEmpty || message.trim().isEmpty) {
      return 'Title and message are required.';
    }
    return previewBlocker;
  }

  bool get canSend => !busy && sendBlocker == null;

  CustomNotificationRequest _request({bool forPreview = false}) =>
      CustomNotificationRequest(
        audienceCompanies: audienceCompanies,
        audienceAgents: audienceAgents,
        includeCompanyAgents: includeCompanyAgents,
        brokerCompanyIds: _ids(companyIds),
        brokerAgentIds: _ids(agentIds),
        manualRecipients: validManuals,
        channels: [
          for (final c in NotifChannel.values)
            if (channels.contains(c)) c,
        ],
        title: forPreview && title.trim().isEmpty ? 'Preview' : title.trim(),
        message: forPreview && message.trim().isEmpty
            ? 'Preview'
            : message.trim(),
      );

  // Inputs -----------------------------------------------------------------

  void _changed() {
    preview = null;
    notifyListeners();
  }

  void setAudienceCompanies(bool v) {
    audienceCompanies = v;
    _changed();
  }

  void setAudienceAgents(bool v) {
    audienceAgents = v;
    _changed();
  }

  void setIncludeCompanyAgents(bool v) {
    includeCompanyAgents = v;
    _changed();
  }

  void setCompanies(Set<String> v) {
    companyIds = v;
    _changed();
  }

  void setAgents(Set<String> v) {
    agentIds = v;
    _changed();
  }

  void toggleChannel(NotifChannel c) {
    channels = channels.contains(c)
        ? (Set.of(channels)..remove(c))
        : (Set.of(channels)..add(c));
    _changed();
  }

  void addManual() {
    manuals = [...manuals, ManualContact.blank()];
    _changed();
  }

  void updateManual(ManualContact c) {
    manuals = [for (final m in manuals) m.id == c.id ? c : m];
    _changed();
  }

  void removeManual(String id) {
    manuals = manuals.where((m) => m.id != id).toList();
    _changed();
  }

  /// Typing does not rebuild the page, except when the Send button should
  /// switch between enabled and disabled. The reach preview only depends on
  /// who and how, so it stays valid while the text changes.
  void setTitle(String v) {
    final could = sendBlocker == null;
    title = v;
    if (could != (sendBlocker == null)) notifyListeners();
  }

  void setMessage(String v) {
    final could = sendBlocker == null;
    message = v;
    if (could != (sendBlocker == null)) notifyListeners();
  }

  // Actions ----------------------------------------------------------------

  /// Returns an error message, or null (the result is in [preview]).
  Future<String?> runPreview() async {
    final blocker = previewBlocker;
    if (blocker != null) return blocker;
    previewing = true;
    notifyListeners();
    try {
      preview = await _service.customPreview(_request(forPreview: true));
      return null;
    } catch (e) {
      preview = null;
      return friendly(e);
    } finally {
      previewing = false;
      notifyListeners();
    }
  }

  Future<ActionResult> send() async {
    final blocker = sendBlocker;
    if (blocker != null) return (ok: false, message: blocker);
    if (busy) return (ok: false, message: 'Another send is in progress.');
    sending = true;
    error = null;
    progress = '';
    notifyListeners();
    try {
      final ticket = await _service.customSend(_request());
      final run = await drain(ticket.id, 'Campaign', _service.customProcess);
      await loadCampaigns();
      return outcome(run, resumeHint: resumeHint);
    } catch (e) {
      return (ok: false, message: friendly(e));
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  Future<ActionResult> resume(int campaignId) async {
    if (busy) return (ok: false, message: 'Another send is in progress.');
    sending = true;
    notifyListeners();
    try {
      final run = await drain(campaignId, 'Campaign', _service.customProcess);
      await loadCampaigns();
      return outcome(run, resumeHint: 'Try Resume again.');
    } finally {
      sending = false;
      notifyListeners();
    }
  }

  List<int> _ids(Iterable<String> v) => [
    for (final s in v)
      if (int.tryParse(s) != null) int.parse(s),
  ];
}