import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/finanace/finance_screen.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/global_enquiry_provider.dart';
import 'availability_screen.dart';
import 'broker_notifications_screen.dart';
import 'building_checks_screen.dart';
import 'contract_application_screen.dart';
import 'direct_availability_screen.dart';
import 'global_enquiries_screen.dart';
import 'hold_request_screen.dart';
import 'hub_agents_screen.dart';
import 'onboarding_screen.dart';
import 'profile_screen.dart';
import 'view_request_screen.dart';

typedef _Item = ({IconData icon, String title, String subtitle, Color color, int badge, Widget Function() page});

_Item _item(IconData icon, String title, String subtitle, Color color, Widget Function() page,
        {int badge = 0}) =>
    (icon: icon, title: title, subtitle: subtitle, color: color, badge: badge, page: page);

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  void _open(BuildContext context, Widget page) =>
      Navigator.push(context, CupertinoPageRoute(builder: (_) => page));

  Widget _card(Widget child) => Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border)),
        child: child,
      );

  Widget _group(BuildContext context, String title, List<_Item> items) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 22, 4, 8),
            child: Text(title,
                style: const TextStyle(
                    fontSize: 14, fontWeight: FontWeight.w800, color: AppColors.muted)),
          ),
          _card(Column(children: [
            for (final (i, item) in items.indexed) ...[
              if (i > 0) const Divider(height: 1, indent: 68, color: AppColors.border),
              ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
                leading: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: item.color.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(12)),
                  child: Icon(item.icon, size: 21, color: item.color),
                ),
                title: Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text(item.subtitle,
                    style: const TextStyle(fontSize: 12.5, color: AppColors.muted)),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  if (item.badge > 0)
                    Badge(label: Text(item.badge > 99 ? '99+' : '${item.badge}')),
                  const SizedBox(width: 6),
                  const Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.muted),
                ]),
                onTap: () => _open(context, item.page()),
              ),
            ],
          ])),
        ],
      );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final enquiries = context.watch<GlobalEnquiryProvider>();
    const gold = AppColors.goldDark;
    const green = AppColors.success;
    const red = AppColors.danger;
    const ink = AppColors.ink;
    final name = (user?.name ?? '').trim();

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          const CupertinoSliverNavigationBar(
              largeTitle: Text('More'), backgroundColor: AppColors.background),
          SliverSafeArea(
            top: false,
            sliver: SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 700),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                      _card(ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.ink,
                          child: Text(name.isEmpty ? 'P' : name.characters.first.toUpperCase(),
                              style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.goldLight)),
                        ),
                        title: Text(name.isEmpty ? 'Profile' : name,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        subtitle: Text('${user?.countryCode ?? ''} ${user?.phone ?? ''}'),
                        trailing: const Icon(CupertinoIcons.chevron_right,
                            size: 16, color: AppColors.muted),
                        onTap: () => _open(context, const ProfileScreen()),
                      )),
                      _group(context, 'Requests and approvals', [
                        _item(EneftyIcons.eye_outline, 'View requests', 'Property visits', gold,
                            () => const ViewRequestsScreen()),
                        _item(EneftyIcons.clipboard_text_outline, 'Hold requests',
                            'Approve or reject unit holds', gold, () => const HoldRequestsScreen()),
                        _item(EneftyIcons.document_text_outline, 'Contract applications',
                            'Broker applications and documents', gold,
                            () => const ContractApplicationsScreen()),
                      ]),
                      _group(context, 'Buildings and availability', [
                        _item(EneftyIcons.clipboard_text_outline, 'Building checks',
                            'Verify units in your buildings', red, () => const BuildingChecksScreen()),
                        _item(EneftyIcons.document_download_outline, 'Availability PDF',
                            'Vacant lists for brokers', red, () => const AvailabilityScreen()),
                        _item(EneftyIcons.send_2_outline, 'Direct availability',
                            'Send to any WhatsApp number', red,
                            () => const DirectAvailabilityScreen()),
                      ]),
                      _group(context, 'Financial companies', [
                        _item(EneftyIcons.clipboard_text_outline, 'FC Approvals',
                            'Approve or reject publish requests', gold,
                            () => const FinanceScreen(only: 'pending')),
                        _item(EneftyIcons.document_text_outline, 'FC Published',
                            'Published and unpublished units', gold,
                            () => const FinanceScreen(only: 'published')),
                        _item(EneftyIcons.eye_outline, 'FC View & Hold',
                            'View and hold requests', gold,
                            () => const FinanceScreen(only: 'access')),
                      ]),
                      _group(context, 'Partners', [
                        _item(EneftyIcons.user_add_outline, 'Onboarding',
                            'Registrations and approvals', green, () => const OnboardingScreen()),
                        _item(EneftyIcons.people_outline, 'Hub agents',
                            'Property Hub registrations', green, () => const HubAgentsScreen()),
                      ]),
                      _group(context, 'Messages', [
                        _item(
                            CupertinoIcons.chat_bubble_2,
                            'Global enquiries',
                            'Enquiries, notes and chat',
                            ink,
                            // The provider lives in MainShell, so pass it to the new route.
                            () => ChangeNotifierProvider.value(
                                value: enquiries, child: const GlobalEnquiriesScreen()),
                            badge: enquiries.pendingBadge),
                        _item(Icons.campaign_outlined, 'Broker notifications',
                            'Unit changes and custom messages', ink,
                            () => const BrokerNotificationsScreen()),
                      ]),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}