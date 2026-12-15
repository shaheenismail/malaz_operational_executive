import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/auth_provider.dart';
import '../providers/global_enquiry_provider.dart';
import 'contract_application_screen.dart';
import 'direct_availability_screen.dart';
import 'global_enquiries_screen.dart';
import 'hold_request_screen.dart';
import 'hub_agents_screen.dart';
import 'onboarding_screen.dart';
import 'view_request_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key, required this.onOpenBuildings});
  final VoidCallback onOpenBuildings;
  @override
  State<DashboardScreen> createState() => _DashboardState();
}

class _DashboardState extends State<DashboardScreen> {
  int? views, holds, contracts, buildings;
  bool loading = true, failed = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  /// Same requests and date ranges as the web dashboard.
  Future<void> load() async {
    final api = context.read<DioClient>();
    setState(() {
      loading = true;
      failed = false;
    });
    String day(int ago) =>
        DateTime.now().subtract(Duration(days: ago)).toIso8601String().substring(0, 10);
    final body = <String, dynamic>{
      'from_date': day(90),
      'to_date': day(0),
      'accept_type': '0',
      'property_company_id': 'All',
      'broker_company_id': 'All',
      'broker_agent_id': 'All',
      'row_start': 0,
      'no_of_result': 1,
    };
    // Each count loads on its own, so one failure does not blank the rest.
    Future<int?> count(String path, Map<String, dynamic> data) async {
      try {
        final res = await api.post(path, data);
        final value = path == ApiConstants.buildings
            ? res['total'] ?? (res['data'] as List?)?.length
            : (res['summary'] as Map?)?['pending'];
        return int.tryParse('${value ?? 0}') ?? 0;
      } catch (_) {
        failed = true;
        return null;
      }
    }

    final result = await Future.wait([
      count(ApiConstants.viewList, body),
      count(ApiConstants.holdList, body),
      count(ApiConstants.contractList,
          {...body, 'from_date': day(365), 'application_status': '0'}),
      count(ApiConstants.buildings, {'property_company_id': 'All'}),
    ]);
    if (!mounted) return;
    setState(() {
      views = result[0];
      holds = result[1];
      contracts = result[2];
      buildings = result[3];
      loading = false;
    });
  }

  Future<void> open(Widget page) async {
    await Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
    if (mounted) load();
  }

  Future<void> logout() async {
    final auth = context.read<AuthProvider>();
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need a new OTP to sign in again.'),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (yes == true) await auth.logout();
  }

  Widget tile({required Widget child, required VoidCallback onTap, Color color = AppColors.card}) =>
      Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: AppColors.border)),
        child: InkWell(onTap: onTap, child: child),
      );

  Widget pending(String label, int? value, IconData icon, Widget page) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: tile(
          onTap: () => open(page),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            leading: CircleAvatar(
                backgroundColor: AppColors.beige, child: Icon(icon, color: AppColors.goldDark)),
            title: Text(label, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(value == 0 ? 'All caught up' : 'Waiting for approval'),
            trailing: Row(mainAxisSize: MainAxisSize.min, children: [
              Text('${value ?? '—'}',
                  style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w900,
                      color: (value ?? 0) > 0 ? AppColors.goldDark : AppColors.muted)),
              const SizedBox(width: 6),
              const Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.muted),
            ]),
          ),
        ),
      );

  Widget heading(String text) => Padding(
        padding: const EdgeInsets.only(top: 24, bottom: 12),
        child: Text(text, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
      );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final enquiries = context.watch<GlobalEnquiryProvider>();
    final hour = DateTime.now().hour;
    final greeting = hour < 12 ? 'Good morning' : hour < 18 ? 'Good afternoon' : 'Good evening';
    final waiting = (views ?? 0) + (holds ?? 0) + (contracts ?? 0);
    final pad = Responsive.pagePadding(context);

    final shortcuts = <(String, IconData, int, Widget Function())>[
      ('Send vacant list', EneftyIcons.send_2_outline, 0, () => const DirectAvailabilityScreen()),
      ('Onboarding', EneftyIcons.user_add_outline, 0, () => const OnboardingScreen()),
      ('Hub agents', EneftyIcons.people_outline, 0, () => const HubAgentsScreen()),
      (
        'Enquiries',
        EneftyIcons.message_outline,
        enquiries.pendingBadge,
        () => ChangeNotifierProvider.value(value: enquiries, child: const GlobalEnquiriesScreen())
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: RefreshIndicator.adaptive(
              onRefresh: load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(pad, 16, pad, pad),
                children: [
                  Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(greeting, style: const TextStyle(color: AppColors.muted)),
                        Text(user?.name ?? '',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
                      ]),
                    ),
                    IconButton.outlined(
                        tooltip: 'Log out',
                        onPressed: logout,
                        icon: const Icon(EneftyIcons.logout_outline, color: AppColors.danger)),
                  ]),
                  const SizedBox(height: 16),
                  // Portfolio banner
                  tile(
                    color: AppColors.ink,
                    onTap: widget.onOpenBuildings,
                    child: Padding(
                      padding: const EdgeInsets.all(22),
                      child: Row(children: [
                        Expanded(
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            const Text('Buildings you manage',
                                style: TextStyle(color: Colors.white70)),
                            Text('${buildings ?? '—'}',
                                style: const TextStyle(
                                    fontSize: 44,
                                    fontWeight: FontWeight.w900,
                                    color: AppColors.goldLight)),
                            Text(
                                loading
                                    ? 'Updating…'
                                    : failed
                                        ? 'Some counts did not load. Pull to retry.'
                                        : '$waiting requests waiting for you',
                                style: const TextStyle(color: Colors.white)),
                          ]),
                        ),
                        const Icon(EneftyIcons.buildings_bold, size: 64, color: AppColors.gold),
                      ]),
                    ),
                  ),
                  heading('Needs your action'),
                  pending('View requests', views, EneftyIcons.eye_outline,
                      const ViewRequestsScreen()),
                  pending('Hold requests', holds, EneftyIcons.clipboard_text_outline,
                      const HoldRequestsScreen()),
                  pending('Contract requests', contracts, EneftyIcons.document_text_outline,
                      const ContractApplicationsScreen()),
                  heading('Shortcuts'),
                  LayoutBuilder(
                    builder: (_, box) {
                      final columns = box.maxWidth >= 560 ? 4 : 2;
                      final width = (box.maxWidth - 10 * (columns - 1)) / columns;
                      return Wrap(spacing: 10, runSpacing: 10, children: [
                        for (final (label, icon, badge, page) in shortcuts)
                          SizedBox(
                            width: width,
                            child: tile(
                              onTap: () => open(page()),
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Badge(
                                          isLabelVisible: badge > 0,
                                          label: Text('$badge'),
                                          child: Icon(icon, size: 28, color: AppColors.goldDark)),
                                      const SizedBox(height: 14),
                                      Text(label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(fontWeight: FontWeight.w700)),
                                    ]),
                              ),
                            ),
                          ),
                      ]);
                    },
                  ),
                  heading('Your account'),
                  Text(
                      '${user?.countryCode ?? ''} ${user?.phone ?? ''}\nProperty Operation Executive',
                      style: const TextStyle(color: AppColors.muted, height: 1.6)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}