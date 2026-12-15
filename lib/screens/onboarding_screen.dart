import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart' show Json, Opt, maps;
import '../widgets/availability_widgets.dart';
import 'onboarding_detail_screen.dart';

const appTypes = {
  'property_company': 'Property company',
  'brokerage_company': 'Brokerage company',
  'individual_broker': 'Individual broker',
  'property_owner': 'Property owner',
};
const _statuses = ['Draft', 'Submitted', 'UnderReview', 'ChangesRequested',
  'Approved', 'Activated', 'Suspended', 'Rejected', 'Cancelled'];

Color statusColor(String s) => switch (s) {
      'Approved' || 'Activated' => AppColors.success,
      'Rejected' || 'Suspended' => AppColors.danger,
      'Submitted' || 'ChangesRequested' || 'UnderReview' => AppColors.goldDark,
      _ => AppColors.muted,
    };

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final search = TextEditingController();
  String status = 'All', type = 'All';
  bool expiring = false, loading = true;
  String? error;
  List<Json> rows = [];
  Json summary = {};
  int _run = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  Future<void> load() async {
    final run = ++_run;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await context.read<DioClient>().post(ApiConstants.onboardingList, {
        'keyword': search.text.trim(),
        'status': status,
        'app_type': type,
        'expiring': expiring ? 1 : 0,
      });
      if (!mounted || run != _run) return;
      rows = maps(res['rows']);
      if (res['summary'] is Map) summary = Json.from(res['summary'] as Map);
    } catch (e) {
      if (!mounted || run != _run) return;
      error = '$e';
    }
    setState(() => loading = false);
  }

  Widget _filter(String title, String value, List<Opt> options, ValueChanged<String> set) =>
      SelectRow(title, [('All', 'All'), ...options], {value}, (v) {
        set(v.first);
        load();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        body: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            const CupertinoSliverNavigationBar(
                largeTitle: Text('Onboarding'), backgroundColor: AppColors.background),
            CupertinoSliverRefreshControl(onRefresh: load),
            SliverSafeArea(
              top: false,
              sliver: SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: CupertinoSearchTextField(
                            controller: search,
                            placeholder: 'Name, phone, ref, CR',
                            onSubmitted: (_) => load()),
                      ),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                        child: Row(children: [
                          for (final (value, label, key) in const [
                            ('All', 'All', 'total'),
                            ('Submitted', 'Submitted', 'submitted'),
                            ('UnderReview', 'Under review', 'under_review'),
                            ('Approved', 'Approved', 'approved'),
                            ('Activated', 'Activated', 'activated'),
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceChip(
                                label: Text('$label ${summary[key] ?? 0}'),
                                selected: status == value,
                                showCheckmark: false,
                                onSelected: (_) {
                                  status = value;
                                  load();
                                },
                              ),
                            ),
                        ]),
                      ),
                      section('FILTERS', [
                        _filter('Type', type,
                            [for (final e in appTypes.entries) (e.key, e.value)],
                            (v) => type = v),
                        _filter('Status', status, [for (final s in _statuses) (s, s)],
                            (v) => status = v),
                        CupertinoListTile(
                          title: const Text('Expiring in 30 days'),
                          trailing: CupertinoSwitch(
                              value: expiring,
                              onChanged: (v) {
                                expiring = v;
                                load();
                              }),
                        ),
                      ]),
                      if (loading) const CupertinoActivityIndicator(),
                      if (error != null || (!loading && rows.isEmpty))
                        Padding(
                          padding: const EdgeInsets.all(32),
                          child: Text(error ?? 'No registrations found',
                              textAlign: TextAlign.center),
                        ),
                      for (final r in rows)
                        section('${r['ref_no'] ?? '#${r['ob_application_id']}'}', [
                          CupertinoListTile(
                            padding: const EdgeInsets.all(16),
                            title: Text('${r['display_name'] ?? r['name_en'] ?? r['name_ar'] ?? '—'}'),
                            subtitle: Text(
                                '${appTypes[r['app_type']] ?? r['app_type']} · ${r['country_code'] ?? ''} ${r['phone_no'] ?? ''}'),
                            additionalInfo: Text('${r['status']}',
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: statusColor('${r['status']}'))),
                            trailing: const CupertinoListTileChevron(),
                            onTap: () async {
                              await Navigator.push(
                                  context,
                                  CupertinoPageRoute(
                                      builder: (_) => OnboardingDetailScreen(
                                          int.parse('${r['ob_application_id']}'))));
                              if (mounted) load();
                            },
                          ),
                        ]),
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