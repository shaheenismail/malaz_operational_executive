import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  bool _loading = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refresh());
  }

  Future<void> _refresh() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _error = null;
    });
    final error = await context.read<AuthProvider>().refreshProfile();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
    });
  }

  Future<void> _logout() async {
    final auth = context.read<AuthProvider>();
    final navigator = Navigator.of(context);
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need a new OTP to sign in again.'),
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
    if (yes != true) return;
    await auth.logout();
    // This screen sits on top of the app shell, so close it as well.
    navigator.popUntil((r) => r.isFirst);
  }

  Widget _row(String label, String value) => ListTile(
        title: Text(label, style: const TextStyle(color: AppColors.muted)),
        trailing: Text(value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
      );

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final name = user?.name ?? '';
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: RefreshIndicator.adaptive(
            onRefresh: _refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(Responsive.pagePadding(context)),
              children: [
                if (_loading) const LinearProgressIndicator(minHeight: 2),
                const SizedBox(height: 16),
                Center(
                  child: CircleAvatar(
                    radius: 40,
                    backgroundColor: AppColors.beige,
                    child: Text(name.isEmpty ? '?' : name[0].toUpperCase(),
                        style: const TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w800,
                            color: AppColors.goldDark)),
                  ),
                ),
                const SizedBox(height: 12),
                Text(name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w900)),
                const Text('Property Operation Executive',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: AppColors.muted)),
                const SizedBox(height: 20),
                if (user != null)
                  Card(
                    color: AppColors.card,
                    child: Column(children: [
                      _row('Phone', '${user.countryCode} ${user.phone}'),
                      const Divider(height: 1),
                      _row('Access',
                          user.accessAll ? 'All buildings' : 'Assigned only'),
                      const Divider(height: 1),
                      _row('Executive ID', '${user.id}'),
                    ]),
                  ),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(_error!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: AppColors.danger)),
                  ),
                const SizedBox(height: 24),
                OutlinedButton.icon(
                  onPressed: _logout,
                  icon: const Icon(EneftyIcons.logout_outline,
                      color: AppColors.danger),
                  label: const Text('Log out',
                      style: TextStyle(color: AppColors.danger)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}