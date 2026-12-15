import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart';
import '../widgets/availability_widgets.dart';
import '../widgets/country_code_field.dart';
import 'availability_history_screen.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});
  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  bool manual = false;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        key: ValueKey(manual), // fresh state for each mode
        create: (c) => AvailabilityController(c.read<DioClient>(), manual: manual),
        child: Consumer<AvailabilityController>(builder: (context, a, _) => _page(context, a)),
      );

  Future<void> _generate(BuildContext context, AvailabilityController a) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final summary = await a.generate();
    if (summary == null || !context.mounted) return;
    final open = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: const Text('PDF ready'),
        content: Text(summary),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, false), child: const Text('Close')),
          CupertinoDialogAction(
              isDefaultAction: true,
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Open PDF')),
        ],
      ),
    );
    if (open == true) await openPdf(a.lastPdf!);
  }

  Widget _one(AvailabilityController a, String title, String key, List<Opt> options,
          {String empty = 'All', bool keepAll = true}) =>
      SelectRow(
        title,
        [if (keepAll && !options.any((o) => o.$1 == 'All')) ('All', 'All'), ...options],
        {a.filter[key] as String},
        (v) => a.set(key, v.first),
        empty: empty,
        enabled: a.enabled,
      );

  Widget _many(AvailabilityController a, String title, String key, List<Opt> options) =>
      SelectRow(title, options, (a.filter[key] as List<String>).toSet(),
          (v) => a.set(key, v.toList()),
          multi: true, enabled: a.enabled);

  Widget _segment<T extends Object>(T value, Map<T, String> items, ValueChanged<T> onTap) =>
      Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
        child: SizedBox(
          width: double.infinity,
          child: CupertinoSlidingSegmentedControl<T>(
            groupValue: value,
            children: {for (final e in items.entries) e.key: Text(e.value)},
            onValueChanged: (v) => onTap(v as T),
          ),
        ),
      );

  Widget _page(BuildContext context, AvailabilityController a) {
    final recipients = <Widget>[
      section(
        'RECIPIENTS',
        manual
            ? [
                field('Name', a.name, onChanged: (_) => a.changed()),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: CountryCodeField(
                      value: a.code.text,
                      onChanged: (v) {
                        a.code.text = v;
                        a.changed();
                      }),
                ),
                field('WhatsApp', a.phone,
                    type: TextInputType.phone, onChanged: (_) => a.changed()),
              ]
            : [
                SelectRow('Broker company', a.brokers, {a.broker},
                    (v) => a.setBroker(v.first), empty: 'Select'),
                SelectRow('Agents', a.agents, a.agentIds, (v) {
                  a.agentIds = v;
                  a.changed();
                }, multi: true, empty: 'Optional', enabled: a.enabled),
              ],
      ),
      section(
        'PROPERTY COMPANIES',
        [
          SelectRow('Companies', a.companies, a.companyIds, (v) {
            a.companyIds = v;
            a.changed(inventoryToo: true);
          }, multi: true, empty: 'Select', enabled: a.enabled),
        ],
        footer: manual || a.scope == 'assigned'
            ? 'Your assigned property companies.'
            : 'Active-contract companies for this broker.',
      ),
    ];

    final filters = <Widget>[
      _segment<String>(a.filter['listing_type'] as String,
          const {'All': 'All', '1': 'Rent', '0': 'Sale'}, (v) => a.set('listing_type', v)),
      _segment<String>(
          a.filter['property_business_type'] as String,
          const {'All': 'All', '0': 'Residential', '1': 'Commercial'},
          (v) => a.set('property_business_type', v)),
      section('INVENTORY', [
        _one(a, 'Building', 'v2_building_id', opts(a.inventory['buildings'])),
        _one(a, 'Unit type', 'v2_property_type_unit_id', opts(a.inventory['property_type_units'])),
        _one(a, 'Group by', 'group_by', opts(a.catalog['group_by']),
            empty: 'No grouping', keepAll: false),
        _one(a, 'Order', 'sort_by', opts(a.catalog['sort_by']),
            empty: 'Newest first', keepAll: false),
        field('Search', a.search, onChanged: (_) => a.changed()),
      ]),
      section('MORE FILTERS', [
        CupertinoListTile(
          title: const Text('Advanced filters'),
          trailing: const Icon(CupertinoIcons.slider_horizontal_3),
          onTap: !a.enabled
              ? null
              : () => Navigator.push(
                  context,
                  CupertinoPageRoute(
                    builder: (_) => ListenableBuilder(
                      listenable: a,
                      builder: (_, _) => Scaffold(
                        appBar: AppBar(title: const Text('Advanced filters'), actions: [
                          TextButton(onPressed: a.resetFilters, child: const Text('Reset')),
                        ]),
                        body: ListView(
                          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                          children: [
                            section('PROPERTY', [
                              _one(a, 'Building type', 'building_type_id',
                                  opts(a.inventory['building_types'])),
                              _one(a, 'Furnishing', 'furnishing_status',
                                  opts(a.catalog['furnishing_statuses'])),
                              _one(a, 'Balcony', 'balcony_available',
                                  const [('Yes', 'Yes'), ('No', 'No')]),
                              _one(a, 'Kahramaa', 'kahramaa_included',
                                  const [('Yes', 'Yes'), ('No', 'No')]),
                              _many(a, 'Rooms', 'bathRoomsData', opts(a.catalog['bathrooms'])),
                              _many(a, 'Amenities', 'amenities', opts(a.catalog['amenities'])),
                            ]),
                            section('AREA', [
                              _many(a, 'Countries', 'country_master_id', a.countries),
                              _many(a, 'Locations', 'location', a.areas),
                            ]),
                            section('PRICE AND SIZE (SQM)', [
                              for (final e in a.ranges.entries)
                                field(
                                    const {
                                      'min_price': 'Min price',
                                      'max_price': 'Max price',
                                      'min_size': 'Min size',
                                      'max_size': 'Max size',
                                    }[e.key]!,
                                    e.value,
                                    type: const TextInputType.numberWithOptions(decimal: true),
                                    onChanged: (_) => a.changed()),
                            ]),
                          ],
                        ),
                      ),
                    ),
                  )),
        ),
      ]),
    ];

    final output = <Widget>[
      section('PDF COLUMNS', [
        SelectRow(
          'Columns',
          [for (final c in a.columns) ('${c['name']}', '${c['label']}')],
          {for (final c in a.columns) if (c['selected'] == true) '${c['name']}'},
          (v) {
            for (final c in a.columns) {
              c['selected'] = v.contains('${c['name']}');
            }
            a.changed();
          },
          multi: true,
          empty: 'None',
        ),
      ], footer: 'Malaz360 branded, A2 landscape.'),
      section('SHARING', [
        CupertinoListTile(
          title: const Text('Send on WhatsApp'),
          trailing: CupertinoSwitch(
            value: a.whatsapp,
            activeTrackColor: AppColors.success,
            onChanged: (v) {
              a.whatsapp = v;
              a.changed();
            },
          ),
        ),
        if (a.lastPdf != null)
          CupertinoListTile(
              title: const Text('Open last PDF'),
              trailing: const Icon(CupertinoIcons.doc_text),
              onTap: () => openPdf(a.lastPdf!)),
      ]),
    ];

    Widget column(List<Widget> children) =>
        Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
    final total = a.preview?['total'];
    final status = a.counting
        ? 'Counting units…'
        : total == null
            ? a.blocker ?? 'Ready to generate'
            : '$total vacant units'
                '${truthy(a.preview?['truncated']) ? ' · capped at ${a.preview?['unit_count']}' : ''}';

    return Scaffold(
      body: CustomScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          CupertinoSliverNavigationBar(
            largeTitle: const Text('Availability PDF'),
            backgroundColor: AppColors.background,
            trailing: CupertinoButton(
              padding: EdgeInsets.zero,
              onPressed: () => Navigator.push(context,
                  CupertinoPageRoute(builder: (_) => AvailabilityHistoryScreen(a))),
              child: const Icon(CupertinoIcons.clock),
            ),
          ),
          CupertinoSliverRefreshControl(onRefresh: a.loadMeta),
          SliverToBoxAdapter(
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1100),
                child: column([
                  _segment<bool>(manual, const {false: 'Broker', true: 'Direct WhatsApp'},
                      (v) => setState(() => manual = v)),
                  if (a.loading) const Padding(
                      padding: EdgeInsets.all(12), child: CupertinoActivityIndicator()),
                  if (a.error != null)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Text(a.error!, style: const TextStyle(color: AppColors.danger)),
                    ),
                  if (Responsive.isWide(context))
                    Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(child: column([...recipients, ...output])),
                      Expanded(child: column(filters)),
                    ])
                  else
                    column([...recipients, ...filters, ...output]),
                  const SizedBox(height: 24),
                ]),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
            color: AppColors.card, border: Border(top: BorderSide(color: AppColors.border))),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Text(status, style: const TextStyle(fontSize: 13, color: AppColors.muted)),
              const SizedBox(height: 8),
              SizedBox(
                width: Responsive.isWide(context) ? 420 : double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: a.busy || a.loading || a.blocker != null
                      ? null
                      : () => _generate(context, a),
                  style: FilledButton.styleFrom(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
                  child: a.busy
                      ? const CupertinoActivityIndicator()
                      : Text(a.whatsapp ? 'Generate and send' : 'Generate PDF'),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}