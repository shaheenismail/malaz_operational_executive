import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/building_review%20_screen.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../providers/building_provider.dart';
import '../services/building_service.dart';
import 'building_tickets_screen.dart';

class BuildingChecksScreen extends StatelessWidget {
  const BuildingChecksScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => BuildingProvider(c.read<BuildingService>())..refresh(),
        child: const _Checks(),
      );
}

class _Checks extends StatefulWidget {
  const _Checks();
  @override
  State<_Checks> createState() => _ChecksState();
}

class _ChecksState extends State<_Checks> {
  String state = 'all';
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _push(Widget page, BuildingProvider data) async {
    await Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
    if (mounted) data.refresh();
  }

  String _label(String s) =>
      s == 'verified' ? 'Verified' : s == 'stale' ? 'Changed' : 'Not verified';

  Color _color(String s) => s == 'verified'
      ? AppColors.success
      : s == 'stale' ? AppColors.danger : AppColors.goldDark;

  Widget _row(BuildingProvider data, Building b) => panel([
        Row(children: [
          Expanded(child: Text(b.name, style: bold)),
          pill(_label(b.reviewState), _color(b.reviewState)),
        ]),
        const SizedBox(height: 4),
        Text([b.company, b.area].where((v) => v.isNotEmpty).join(' · '), style: muted),
        Text('${b.available} of ${b.total} units available', style: muted),
        if (b.ticket != null) Text('Open ticket ${b.ticket}', style: muted),
        const SizedBox(height: 8),
        const Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          Text('Check units',
              style: TextStyle(color: AppColors.goldDark, fontWeight: FontWeight.w700)),
          Icon(CupertinoIcons.chevron_right, size: 16, color: AppColors.goldDark),
        ]),
      ], onTap: () => _push(BuildingReviewScreen(b.id), data));

  @override
  Widget build(BuildContext context) {
    final data = context.watch<BuildingProvider>();
    final list = data.items.where((b) => state == 'all' || b.reviewState == state).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Building checks'), actions: [
        TextButton(
            onPressed: () => _push(const BuildingTicketsScreen(), data),
            child: const Text('Tickets')),
      ]),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 700),
          child: RefreshIndicator.adaptive(
            onRefresh: data.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.all(16),
              children: [
                CupertinoSearchTextField(
                  placeholder: 'Building, zone, street, company',
                  onChanged: (v) {
                    _debounce?.cancel();
                    _debounce = Timer(const Duration(milliseconds: 500),
                        () => data.apply(query: v.trim()));
                  },
                ),
                const SizedBox(height: 8),
                Wrap(spacing: 8, children: [
                  for (final s in const ['all', 'unverified', 'stale', 'verified'])
                    ChoiceChip(
                      label: Text(s == 'all' ? 'All' : _label(s)),
                      selected: state == s,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => state = s),
                    ),
                ]),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                      '${list.length} shown, ${data.items.length} of ${data.total} buildings loaded',
                      style: muted),
                ),
                if (data.error != null)
                  panel([Text(data.error!), const Text('Tap to retry', style: muted)],
                      onTap: data.refresh),
                for (final b in list) _row(data, b),
                if (data.loading)
                  const CupertinoActivityIndicator()
                else if (data.hasMore)
                  OutlinedButton(onPressed: data.loadMore, child: const Text('Load more'))
                else if (list.isEmpty && data.error == null)
                  const Padding(
                      padding: EdgeInsets.all(32),
                      child: Text('No buildings in this filter', textAlign: TextAlign.center)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}