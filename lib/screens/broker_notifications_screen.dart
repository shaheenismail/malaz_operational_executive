import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../providers/notification_provider.dart';
import '../services/notification_service.dart';
import 'custom_notification_tab.dart';
import 'unit_changes_tab.dart';

/// Opened from the More tab. Two tabs, one provider each, created here so they
/// are discarded when the screen closes.
class BrokerNotificationsScreen extends StatelessWidget {
  const BrokerNotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (c) =>
            UnitChangesProvider(c.read<BrokerNotificationService>())..init(),
      ),
      ChangeNotifierProvider(
        create: (c) =>
            CustomNotificationProvider(c.read<BrokerNotificationService>())
              ..init(),
      ),
    ],
    child: const _BrokerNotificationsView(),
  );
}

class _BrokerNotificationsView extends StatefulWidget {
  const _BrokerNotificationsView();

  @override
  State<_BrokerNotificationsView> createState() =>
      _BrokerNotificationsViewState();
}

class _BrokerNotificationsViewState extends State<_BrokerNotificationsView> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final unit = context.watch<UnitChangesProvider>();
    final custom = context.watch<CustomNotificationProvider>();
    final loading =
        unit.pendingLoading ||
        unit.historyLoading ||
        custom.metaLoading ||
        custom.campaignsLoading;
    // Read here, above the Scaffold, so it still reports the keyboard.
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final pad = Responsive.pagePadding(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Broker notifications'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loading
                ? null
                : () {
                    unit.refresh();
                    custom.refresh();
                  },
            icon: loading
                ? const CupertinoActivityIndicator()
                : const Icon(CupertinoIcons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: Column(
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(pad, 12, pad, 8),
                child: SizedBox(
                  width: double.infinity,
                  child: CupertinoSlidingSegmentedControl<int>(
                    groupValue: _tab,
                    backgroundColor: AppColors.beige,
                    thumbColor: AppColors.card,
                    children: const {
                      0: Padding(
                        padding: EdgeInsets.symmetric(vertical: 9),
                        child: Text('Unit changes'),
                      ),
                      1: Padding(
                        padding: EdgeInsets.symmetric(vertical: 9),
                        child: Text('Custom message'),
                      ),
                    },
                    onValueChanged: (v) {
                      if (v == null) return;
                      FocusManager.instance.primaryFocus?.unfocus();
                      setState(() => _tab = v);
                    },
                  ),
                ),
              ),
              Expanded(
                // Both tabs stay alive so nothing typed is lost when switching.
                child: IndexedStack(
                  index: _tab,
                  children: [
                    UnitChangesTab(keyboardOpen: keyboardOpen),
                    CustomNotificationTab(keyboardOpen: keyboardOpen),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}