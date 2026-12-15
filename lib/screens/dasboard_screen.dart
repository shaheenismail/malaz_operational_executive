import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/building_provider.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key, required this.onOpenBuildings});
  final VoidCallback onOpenBuildings;

  Future<void> _logout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (yes == true) await auth.logout();
  }

  Widget _stat(String label, int value, IconData icon) => Card(
        color: AppColors.card,
        child: ListTile(
          contentPadding: const EdgeInsets.all(16),
          onTap: onOpenBuildings,
          title: Text(label, style: const TextStyle(color: AppColors.muted)),
          subtitle: Text('$value',
              style:
                  const TextStyle(fontSize: 32, fontWeight: FontWeight.w900)),
          trailing: Icon(icon, size: 32, color: AppColors.goldDark),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final data = context.watch<BuildingProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Dashboard'), actions: [
        IconButton(
          tooltip: 'Log out',
          onPressed: () => _logout(context),
          icon:
              const Icon(EneftyIcons.logout_outline, color: AppColors.danger),
        ),
      ]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: RefreshIndicator.adaptive(
            onRefresh: () async => data.init(),
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(Responsive.pagePadding(context)),
              children: [
                Text('Hello, ${user?.name ?? ''}',
                    style: const TextStyle(
                        fontSize: 28, fontWeight: FontWeight.w900)),
                const SizedBox(height: 16),
                _stat('Matched buildings', data.total,
                    EneftyIcons.buildings_outline),
                _stat('Companies', data.companyCount,
                    EneftyIcons.profile_2user_outline),
              ],
            ),
          ),
        ),
      ),
    );
  }
}