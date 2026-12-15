import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../providers/auth_provider.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  static const _menu = [
    ('Buildings', EneftyIcons.building_outline),
    ('View requests', EneftyIcons.eye_outline),
    ('Hold requests', EneftyIcons.clipboard_text_outline),
    ('Contract requests', EneftyIcons.document_text_outline),
    ('Onboarding', EneftyIcons.user_add_outline),
    ('Hub agents', EneftyIcons.profile_2user_outline),
    ('Finance', EneftyIcons.bank_outline),
    ('Global enquiries', EneftyIcons.message_outline),
  ];

  Future<void> _confirmLogout(BuildContext context) async {
    final auth = context.read<AuthProvider>();
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (dialog) => CupertinoAlertDialog(
        title: const Text('Log out?'),
        content: const Text('You will need a new OTP to sign in again.'),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('Log out')),
        ],
      ),
    );
    if (yes == true) await auth.logout();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().user;
    final pad = Responsive.pagePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('MALAZ 360'),
        actions: [
          IconButton(
            tooltip: 'Log out',
            onPressed: () => _confirmLogout(context),
            icon: const Icon(EneftyIcons.logout_outline,
                color: AppColors.danger),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: CustomScrollView(
              physics: const BouncingScrollPhysics(),
              slivers: [
                SliverPadding(
                  padding: EdgeInsets.all(pad),
                  sliver: SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Hello, ${user?.name ?? ''}',
                            style: const TextStyle(
                                fontSize: 30, fontWeight: FontWeight.w900)),
                        Text('${user?.countryCode ?? ''} ${user?.phone ?? ''}',
                            style: const TextStyle(color: AppColors.muted)),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(pad, 0, pad, pad),
                  sliver: SliverGrid.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 240,
                      mainAxisExtent: 132,
                      mainAxisSpacing: 14,
                      crossAxisSpacing: 14,
                    ),
                    itemCount: _menu.length,
                    itemBuilder: (context, i) =>
                        _MenuCard(_menu[i].$1, _menu[i].$2),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _MenuCard extends StatelessWidget {
  const _MenuCard(this.label, this.icon);
  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        elevation: 0,
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: const BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          onTap: () {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(content: Text('$label is coming soon')));
          },
          child: Container(
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.gold, width: 3)),
            ),
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                CircleAvatar(
                  backgroundColor: AppColors.beige,
                  child: Icon(icon, color: AppColors.goldDark),
                ),
                Text(label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ],
            ),
          ),
        ),
      );
}