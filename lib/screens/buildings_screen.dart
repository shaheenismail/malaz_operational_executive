import 'dart:async';
import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/building_review%20_screen.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../providers/building_provider.dart';
import '../widgets/availability_widgets.dart';
import 'building_tickets_screen.dart';
import 'incharges_screen.dart';

const _groups = {
  'Property': {
    'property_company_id': 'Company',
    'building_type_id': 'Building type',
    'v2_property_type_unit_id': 'Unit type',
    'listing_type': 'Listing',
    'property_business_type': 'Business type',
  },
  'Location': {'area_id': 'Area', 'zone': 'Zone', 'street': 'Street'},
  'Record status': {
    'contact_details': 'Incharges',
    'images': 'Images',
    'contract_done': 'Contract done',
  },
};
const _fixed = {
  'listing_type': [Option(1, 'Rent'), Option(0, 'Sale')],
  'property_business_type': [Option(0, 'Residential'), Option(1, 'Commercial')],
  'contract_done': [Option('Yes', 'Yes'), Option('No', 'No')],
  'contact_details': [
    Option('with_contact_details', 'With incharges'),
    Option('without_contact_details', 'Without incharges')
  ],
  'images': [Option('with_images', 'With images'), Option('without_images', 'Without images')],
};

class BuildingsScreen extends StatefulWidget {
  const BuildingsScreen({super.key});
  @override
  State<BuildingsScreen> createState() => _BuildingsScreenState();
}

class _BuildingsScreenState extends State<BuildingsScreen> {
  Timer? _debounce;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> _filters(BuildingProvider data) async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!data.meta.containsKey('area_id')) await data.loadMeta();
    if (!mounted) return;
    var draft = {...data.filters};
    final apply = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (s) => FractionallySizedBox(
        heightFactor: .9,
        child: StatefulBuilder(
          builder: (_, update) => Column(children: [
            Expanded(
              child: ListView(children: [
                for (final g in _groups.entries)
                  section(g.key.toUpperCase(), [
                    for (final f in g.value.entries)
                      SelectRow(f.value, [
                        ('All', 'All'),
                        for (final o in _fixed[f.key] ?? data.meta[f.key] ?? <Option>[])
                          ('${o.value}', o.label),
                      ], {'${draft[f.key]?.value ?? 'All'}'}, (v) {
                        update(() {
                          draft.remove(f.key);
                          for (final o in _fixed[f.key] ?? data.meta[f.key] ?? <Option>[]) {
                            if ('${o.value}' == v.first) draft[f.key] = o;
                          }
                        });
                      }),
                  ]),
              ]),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  TextButton(onPressed: () => update(() => draft = {}), child: const Text('Reset')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: FilledButton(
                          onPressed: () => Navigator.pop(s, true),
                          child: const Text('Show buildings'))),
                ]),
              ),
            ),
          ]),
        ),
      ),
    );
    if (apply == true) await data.apply(selected: draft);
  }

  Future<void> _push(Widget page, BuildingProvider data) async {
    await Navigator.push(context, CupertinoPageRoute(builder: (_) => page));
    if (mounted) data.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<BuildingProvider>();
    return Scaffold(
      body: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical && n.metrics.extentAfter < 300 && data.error == null) {
            data.loadMore();
          }
          return false;
        },
        child: CustomScrollView(
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
          slivers: [
            CupertinoSliverNavigationBar(
              largeTitle: const Text('Buildings'),
              backgroundColor: AppColors.background,
              trailing: CupertinoButton(
                padding: EdgeInsets.zero,
                onPressed: () => _push(const BuildingTicketsScreen(), data),
                child: const Text('Tickets'),
              ),
            ),
            CupertinoSliverRefreshControl(onRefresh: data.refresh),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.list(children: [
                Row(children: [
                  Expanded(
                    child: CupertinoSearchTextField(
                      placeholder: 'Name, zone, street, company',
                      onChanged: (v) {
                        _debounce?.cancel();
                        _debounce = Timer(const Duration(milliseconds: 500),
                            () => data.apply(query: v.trim()));
                      },
                    ),
                  ),
                  const SizedBox(width: 8),
                  Badge(
                    isLabelVisible: data.filters.isNotEmpty,
                    label: Text('${data.filters.length}'),
                    child: IconButton.filledTonal(
                        onPressed: () => _filters(data),
                        icon: const Icon(CupertinoIcons.slider_horizontal_3)),
                  ),
                ]),
                Wrap(spacing: 8, children: [
                  for (final f in data.filters.entries)
                    InputChip(
                      label: Text(f.value.label),
                      onDeleted: () => data.apply(selected: {...data.filters}..remove(f.key)),
                    ),
                ]),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text('${data.total} buildings', style: muted),
                ),
                if (data.error != null)
                  panel([Text(data.error!), const Text('Tap to retry', style: muted)], onTap: data.init),
                if (data.items.isEmpty && !data.loading && data.error == null)
                  const Padding(
                      padding: EdgeInsets.all(40),
                      child: Text('No buildings found. Try other filters.', textAlign: TextAlign.center)),
              ]),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              sliver: SliverList.builder(
                itemCount: data.items.length,
                itemBuilder: (_, i) => _card(data, data.items[i]),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: data.loading ? const CupertinoActivityIndicator() : null,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _card(BuildingProvider data, Building b) => panel([
        Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(child: Text(b.name, style: bold)),
          const SizedBox(width: 8),
          b.reviewState == 'verified'
              ? pill('Verified', AppColors.success)
              : pill(b.reviewState == 'stale' ? 'Changed' : 'Not verified', AppColors.goldDark),
        ]),
        Text(b.company, style: muted),
        Text([b.type, b.area, b.listing, b.business].where((v) => v.isNotEmpty).join(' · '),
            style: muted),
        const SizedBox(height: 12),
        Text('${b.available} of ${b.total} units available',
            style: const TextStyle(fontWeight: FontWeight.w700)),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: b.total > 0 ? (b.available / b.total).clamp(0.0, 1.0) : 0,
          minHeight: 6,
          borderRadius: BorderRadius.circular(6),
          backgroundColor: AppColors.beige,
        ),
        if (b.ticket != null) ...[
          const SizedBox(height: 8),
          Text('Open ticket ${b.ticket}', style: const TextStyle(color: AppColors.danger, fontSize: 13)),
        ],
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: OutlinedButton.icon(
              icon: const Icon(EneftyIcons.profile_2user_outline, size: 18),
              label: Text('Incharges ${b.inchargeCount}'),
              onPressed: () => Navigator.push(
                  context,
                  CupertinoPageRoute(
                      builder: (_) => InchargesScreen(
                          building: b, onCount: (n) => data.setInchargeCount(b, n)))),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
              child: FilledButton(
                  onPressed: () => _push(BuildingReviewScreen(b.id), data),
                  child: const Text('Review units'))),
        ]),
      ]);
}