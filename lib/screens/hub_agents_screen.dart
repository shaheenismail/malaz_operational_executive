import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart' show Json, maps;
import '../widgets/availability_widgets.dart';

String _when(dynamic v) {
  final d = DateTime.tryParse('${v ?? ''}')?.toLocal();
  if (d == null) return '${v ?? '—'}';
  const m = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
  String two(int n) => '$n'.padLeft(2, '0');
  return '${two(d.day)} ${m[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)}';
}

class HubAgentsScreen extends StatefulWidget {
  const HubAgentsScreen({super.key});
  @override
  State<HubAgentsScreen> createState() => _HubAgentsState();
}

class _HubAgentsState extends State<HubAgentsScreen> {
  late final DioClient api = context.read<DioClient>();
  final search = TextEditingController();
  List<Json> tenants = [], users = [];
  Json summary = {};
  String companyId = '', status = 'pending';
  String? error;
  bool loading = true;
  int? busyId;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    loadTenants();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> loadTenants() async {
    try {
      final res = await api.get(ApiConstants.hubTenants);
      if (!mounted) return;
      tenants = maps(res['tenants']);
      if (!tenants.any((t) => '${t['property_company_id']}' == companyId)) {
        companyId = tenants.isEmpty ? '' : '${tenants.first['property_company_id']}';
      }
      await loadDesk();
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          loading = false;
        });
      }
    }
  }

  Future<void> loadDesk() async {
    final run = ++_run;
    if (companyId.isEmpty) {
      setState(() {
        users = [];
        summary = {};
        loading = false;
        error = null;
      });
      return;
    }
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final id = int.parse(companyId);
      final res = await Future.wait([
        api.postForCompany(ApiConstants.hubSummary, id, {'property_company_id': id}),
        api.postForCompany(
            ApiConstants.hubUsers, id, {'property_company_id': id, 'status': status}),
      ]);
      if (!mounted || run != _run) return;
      summary = res[0];
      users = maps(res[1]['users']);
    } catch (e) {
      if (!mounted || run != _run) return;
      error = '$e';
      users = [];
    }
    setState(() => loading = false);
  }

  Future<void> refresh() => tenants.isEmpty ? loadTenants() : loadDesk();

  void setStatus(String s) {
    status = s;
    loadDesk();
  }

  void toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  Future<void> review(Json user, String next) async {
    final reject = next == 'rejected';
    var note = '';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (d) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + MediaQuery.viewInsetsOf(d).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${reject ? 'Reject' : 'Approve'} ${user['name']}?',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text(reject
              ? 'Their registration will be rejected.'
              : 'They will be able to sign in to Property Hub.'),
          if (reject) ...[
            const SizedBox(height: 16),
            CupertinoTextField(
                placeholder: 'Note for the applicant (optional)',
                maxLines: 4,
                padding: const EdgeInsets.all(14),
                onChanged: (v) => note = v),
          ],
          const SizedBox(height: 20),
          _primary(reject ? 'Reject agent' : 'Approve agent',
              reject ? AppColors.danger : AppColors.success, () => Navigator.pop(d, true)),
          TextButton(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
        ]),
      ),
    );
    if (ok != true) return;
    if (!mounted || companyId.isEmpty) return;
    final id = int.parse(companyId);
    setState(() => busyId = int.tryParse('${user['id']}'));
    try {
      await api.postForCompany(ApiConstants.hubReview, id, {
        'property_company_id': id,
        'id': user['id'],
        'status': next,
        'review_note': note,
      });
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      toast(reject
          ? 'Agent rejected. Registration was rejected.'
          : 'Agent approved. They can sign in to Property Hub.');
      await loadDesk();
    } catch (e) {
      if (!mounted) return;
      setState(() => error = '$e');
      toast('$e');
    }
    if (mounted) setState(() => busyId = null);
  }

  static const _muted = TextStyle(fontSize: 13, color: AppColors.muted);

  Widget _primary(String label, Color color, VoidCallback? onTap) => SizedBox(
        height: 48,
        child: FilledButton(
          onPressed: onTap,
          style: FilledButton.styleFrom(
              backgroundColor: color,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
          child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
        ),
      );

  Color _tone(String s) => s == 'approved'
      ? AppColors.success
      : s == 'rejected' ? AppColors.danger : AppColors.goldDark;

  Widget _identity(Json u) {
    final name = '${u['name'] ?? ''}'.trim();
    final company = '${u['company_name'] ?? ''}';
    final s = '${u['status']}';
    return Row(children: [
      Container(
        width: 48,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: AppColors.beige, borderRadius: BorderRadius.circular(16)),
        child: Text(name.isEmpty ? 'A' : name.characters.first.toUpperCase(),
            style: const TextStyle(
                fontSize: 19, fontWeight: FontWeight.w800, color: AppColors.goldDark)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(name, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          Text(company.isEmpty ? 'Individual agent' : company,
              maxLines: 1, overflow: TextOverflow.ellipsis, style: _muted),
        ]),
      ),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: _tone(s).withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
        child: Text(s.isEmpty ? '' : s[0].toUpperCase() + s.substring(1),
            style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _tone(s))),
      ),
    ]);
  }

  Widget _decisions(Json u, {VoidCallback? before}) {
    final s = '${u['status']}';
    if (busyId != null && '$busyId' == '${u['id']}') {
      return const CupertinoActivityIndicator();
    }
    VoidCallback? act(String next) => busyId != null
        ? null
        : () {
            before?.call();
            review(u, next);
          };
    return Row(children: [
      if (s != 'rejected')
        Expanded(child: _primary('Reject', AppColors.danger, act('rejected'))),
      if (s != 'rejected' && s != 'approved') const SizedBox(width: 10),
      if (s != 'approved')
        Expanded(child: _primary('Approve', AppColors.success, act('approved'))),
    ]);
  }

  Future<void> open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication) && mounted) {
      toast('Could not open this on your device');
    }
  }

  void details(Json u) {
    final mobile = '${u['mobile'] ?? ''}';
    final email = '${u['email'] ?? ''}';
    final digits = mobile.replaceAll(RegExp(r'\D'), '');
    Widget info(String label, String value) => Padding(
          padding: const EdgeInsets.only(top: 14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(label, style: _muted),
            SelectableText(value.isEmpty ? '—' : value, style: const TextStyle(fontSize: 16)),
          ]),
        );
    Widget contact(IconData icon, String label, Uri? uri) => Expanded(
          child: Column(children: [
            IconButton.filledTonal(
                onPressed: uri == null ? null : () => open(uri), icon: Icon(icon)),
            Text(label, style: _muted),
          ]),
        );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (d) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          _identity(u),
          const SizedBox(height: 20),
          Row(children: [
            contact(CupertinoIcons.phone, 'Call',
                mobile.isEmpty ? null : Uri(scheme: 'tel', path: mobile)),
            contact(CupertinoIcons.chat_bubble, 'WhatsApp',
                digits.isEmpty ? null : Uri.parse('https://wa.me/$digits')),
            contact(CupertinoIcons.mail, 'Email',
                email.isEmpty ? null : Uri(scheme: 'mailto', path: email)),
          ]),
          info('Mobile', mobile),
          info('Email', email),
          info('Account type', '${u['account_type'] ?? ''}'),
          info('Submitted', _when(u['created_at'])),
          if ('${u['review_note'] ?? ''}'.isNotEmpty) info('Review note', '${u['review_note']}'),
          const SizedBox(height: 24),
          _decisions(u, before: () => Navigator.pop(d)),
        ]),
      ),
    );
  }

  BoxDecoration get _box => BoxDecoration(
        color: AppColors.card,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      );

  Widget agent(Json u) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
        child: Material(
          color: Colors.transparent,
          child: Ink(
            decoration: _box,
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => details(u),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  _identity(u),
                  const SizedBox(height: 12),
                  Text('${u['account_type'] ?? ''}, submitted ${_when(u['created_at'])}',
                      style: _muted),
                  Text('${u['mobile'] ?? ''}', style: _muted),
                  Text('${u['email'] ?? ''}', style: _muted),
                  if ('${u['review_note'] ?? ''}'.isNotEmpty)
                    Text('Note: ${u['review_note']}', style: _muted),
                  if (u['status'] == 'pending') ...[
                    const SizedBox(height: 14),
                    _decisions(u),
                  ],
                ]),
              ),
            ),
          ),
        ),
      );

  Widget tabs(Map<String, int> counts) => Container(
        margin: const EdgeInsets.fromLTRB(20, 16, 20, 12),
        padding: const EdgeInsets.all(4),
        decoration:
            BoxDecoration(color: AppColors.beige, borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          for (final e in counts.entries)
            Expanded(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticFeedback.selectionClick();
                  setStatus(e.key);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  decoration: BoxDecoration(
                      color: status == e.key ? AppColors.card : Colors.transparent,
                      borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    Text('${e.value}',
                        style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: status == e.key ? AppColors.ink : AppColors.muted)),
                    FittedBox(
                        child: Text(e.key[0].toUpperCase() + e.key.substring(1), style: _muted)),
                  ]),
                ),
              ),
            ),
        ]),
      );

  @override
  Widget build(BuildContext context) {
    final q = search.text.trim().toLowerCase();
    final list = users
        .where((u) => ['name', 'email', 'mobile', 'company_name', 'account_type']
            .map((k) => '${u[k] ?? ''}')
            .join(' ')
            .toLowerCase()
            .contains(q))
        .toList();
    final companies = [
      for (final t in tenants)
        ('${t['property_company_id']}',
            '${t['brand_name'] ?? t['company_name'] ?? 'Company'} (${t['slug']})')
    ];
    int n(String k) => int.tryParse('${summary[k] ?? 0}') ?? 0;

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          const CupertinoSliverNavigationBar(
              largeTitle: Text('Hub agents'), backgroundColor: AppColors.background),
          CupertinoSliverRefreshControl(onRefresh: refresh),
          SliverSafeArea(
            top: false,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    if (error != null)
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Text(error!, style: const TextStyle(color: AppColors.danger)),
                      ),
                    if (tenants.isEmpty && !loading)
                      const Padding(
                        padding: EdgeInsets.all(40),
                        child: Text(
                            'No Property Hub companies\n\nNone of your assigned companies have Property Hub enabled yet.',
                            textAlign: TextAlign.center),
                      )
                    else ...[
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        clipBehavior: Clip.antiAlias,
                        decoration: _box,
                        child: SelectRow('Company', companies, {companyId}, (v) {
                          companyId = v.first;
                          loadDesk();
                        }, empty: 'Select company'),
                      ),
                      tabs({
                        'pending': n('pending_users'),
                        'approved': n('approved_users'),
                        'rejected': n('rejected_users'),
                        'all': n('pending_users') + n('approved_users') + n('rejected_users'),
                      }),
                      Container(
                        margin: const EdgeInsets.symmetric(horizontal: 20),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                        decoration: BoxDecoration(
                            color: AppColors.ink, borderRadius: BorderRadius.circular(20)),
                        child: Row(children: [
                          Expanded(
                              child: Text(
                                  'Open requests: ${n('open_enquiries') + n('open_views') + n('open_holds')}',
                                  style: const TextStyle(
                                      color: AppColors.goldLight, fontWeight: FontWeight.w800))),
                          Flexible(
                              child: Text(
                                  '${n('open_enquiries')} enquiry, ${n('open_views')} view, ${n('open_holds')} hold',
                                  textAlign: TextAlign.end,
                                  style: const TextStyle(color: Colors.white, fontSize: 12))),
                        ]),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: CupertinoSearchTextField(
                          controller: search,
                          placeholder: 'Name, email, mobile…',
                          onChanged: (_) => setState(() {}),
                          onSuffixTap: () => setState(search.clear),
                        ),
                      ),
                      for (final t in tenants.where((t) => '${t['property_company_id']}' == companyId))
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                          child: Text(
                              loading
                                  ? 'Loading agents…'
                                  : '${list.length} result${list.length == 1 ? '' : 's'} in ${t['brand_name'] ?? t['company_name']} (${t['slug']})',
                              style: _muted),
                        ),
                      if (loading)
                        const Padding(
                            padding: EdgeInsets.all(24), child: CupertinoActivityIndicator())
                      else if (list.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(
                              'No agents in this filter\n\n${status == 'pending' ? 'New registrations will show up here for approval.' : 'Try another status or clear the search.'}',
                              textAlign: TextAlign.center),
                        )
                      else
                        for (final u in list) agent(u),
                    ],
                    const SizedBox(height: 24),
                  ]),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}