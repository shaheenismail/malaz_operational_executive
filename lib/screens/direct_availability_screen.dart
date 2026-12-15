import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart';
import '../widgets/availability_widgets.dart';
import '../widgets/country_code_field.dart';
import 'availability_history_screen.dart';

const _muted = TextStyle(fontSize: 13, color: AppColors.muted);
const _columnGroups = {
  'Listing': ['listing_type_value', 'property_business_type_value', 'building_name', 'property_type_unit'],
  'Pricing and size': ['unit_count', 'price', 'bathrooms', 'size', 'free_months'],
  'Features': ['furnishing_status_value', 'balcony_available', 'sea_view', 'kahramaa_included_value', 'internet_included_value'],
  'Reference': ['unitcode', 'last_updated_value', 'executive_verified_value', 'property_company', 'v2_building_name', 'map'],
};

class DirectAvailabilityScreen extends StatelessWidget {
  const DirectAvailabilityScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => AvailabilityController(c.read<DioClient>(), manual: true),
        child: const _Flow(),
      );
}

class _Flow extends StatefulWidget {
  const _Flow();
  @override
  State<_Flow> createState() => _FlowState();
}

class _FlowState extends State<_Flow> {
  int step = 0;

  void go(int next) {
    FocusManager.instance.primaryFocus?.unfocus();
    HapticFeedback.selectionClick();
    setState(() => step = next);
  }

  Widget card(String title, List<Widget> children, {Widget? action}) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        // Material, so tiles and ripples inside paint correctly.
        child: Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(20),
              side: const BorderSide(color: AppColors.border)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(children: [
                Expanded(
                    child: Text(title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                if (action != null) action,
              ]),
              const SizedBox(height: 12),
              ...children,
            ]),
          ),
        ),
      );

  InputDecoration deco(String label, [IconData? icon]) => InputDecoration(
        labelText: label,
        prefixIcon: icon == null ? null : Icon(icon, size: 20),
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      );

  Widget input(String label, TextEditingController c, ValueChanged<String> onChanged,
          {IconData? icon, TextInputType? type, List<TextInputFormatter>? formatters}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextField(
            controller: c,
            keyboardType: type,
            inputFormatters: formatters,
            textCapitalization: TextCapitalization.words,
            decoration: deco(label, icon),
            onChanged: onChanged),
      );

  Widget chip(String label, bool selected, VoidCallback onTap) => FilterChip(
        label: Text(label),
        selected: selected,
        showCheckmark: false,
        backgroundColor: AppColors.background,
        selectedColor: AppColors.ink,
        labelStyle: TextStyle(color: selected ? Colors.white : AppColors.ink),
        side: BorderSide.none,
        shape: const StadiumBorder(),
        onSelected: (_) => onTap(),
      );

  Widget choice(AvailabilityController a, String title, String key, List<Opt> options) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(title, style: _muted),
          Wrap(spacing: 8, children: [
            for (final (value, label) in options)
              chip(label, a.filter[key] == value, () => a.set(key, value)),
          ]),
        ]),
      );

  Widget picker(String title, List<Opt> options, Set<String> selected,
          ValueChanged<Set<String>> onDone,
          {bool multi = false, String empty = 'All'}) =>
      Container(
        margin: const EdgeInsets.only(bottom: 8),
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
            color: AppColors.background, borderRadius: BorderRadius.circular(14)),
        child: SelectRow(title, options, selected, onDone, multi: multi, empty: empty),
      );

  Widget single(AvailabilityController a, String title, String key, List<Opt> options) =>
      picker(title, [if (!options.any((o) => o.$1 == 'All')) ('All', 'All'), ...options],
          {a.filter[key] as String}, (v) => a.set(key, v.first));

  Widget many(AvailabilityController a, String title, String key, List<Opt> options) =>
      picker(title, options, (a.filter[key] as List<String>).toSet(),
          (v) => a.set(key, v.toList()),
          multi: true);

  // Step 1
  List<Widget> recipient(AvailabilityController a) => [
        card('Who should receive it?', [
          input('Recipient name', a.name, (_) => setState(() {}), icon: CupertinoIcons.person),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 108,
              child: CountryCodeField(
                  value: a.code.text, onChanged: (v) => setState(() => a.code.text = v)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: input('WhatsApp number', a.phone, (_) => setState(() {}),
                  type: TextInputType.phone,
                  formatters: [FilteringTextInputFormatter.digitsOnly]),
            ),
          ]),
        ]),
      ];

  // Step 2
  List<Widget> units(AvailabilityController a) {
    const yesNo = [('All', 'All'), ('Yes', 'Yes'), ('No', 'No')];
    return [
      card('Property companies', [
        picker('Companies', a.companies, a.companyIds, (v) {
          a.companyIds = v;
          a.changed(inventoryToo: true);
        }, multi: true, empty: 'Select'),
        const Text('Your assigned property companies.', style: _muted),
      ]),
      card('What are they looking for?', [
        choice(a, 'Listing', 'listing_type', const [('All', 'All'), ('1', 'Rent'), ('0', 'Sale')]),
        choice(a, 'Business type', 'property_business_type',
            const [('All', 'All'), ('0', 'Residential'), ('1', 'Commercial')]),
        single(a, 'Building', 'v2_building_id', opts(a.inventory['buildings'])),
        single(a, 'Unit type', 'v2_property_type_unit_id', opts(a.inventory['property_type_units'])),
        input('Search unit code, building, area', a.search, (_) => a.changed(),
            icon: CupertinoIcons.search),
      ], action: TextButton(onPressed: a.resetFilters, child: const Text('Reset'))),
      card('Narrow it down', [
        ExpansionTile(
          title: const Text('More filters'),
          tilePadding: EdgeInsets.zero,
          shape: const Border(),
          children: [
            single(a, 'Building type', 'building_type_id', opts(a.inventory['building_types'])),
            single(a, 'Furnishing', 'furnishing_status', opts(a.catalog['furnishing_statuses'])),
            choice(a, 'Balcony', 'balcony_available', yesNo),
            choice(a, 'Kahramaa included', 'kahramaa_included', yesNo),
            many(a, 'Countries', 'country_master_id', a.countries),
            many(a, 'Locations', 'location', a.areas),
            many(a, 'Rooms', 'bathRoomsData', opts(a.catalog['bathrooms'])),
            many(a, 'Amenities', 'amenities', opts(a.catalog['amenities'])),
            for (final (first, second) in const [
              (('min_price', 'Min price'), ('max_price', 'Max price')),
              (('min_size', 'Min sqm'), ('max_size', 'Max sqm')),
            ])
              Row(children: [
                for (final (key, label) in [first, second])
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                      child: input(label, a.ranges[key]!, (_) => a.changed(),
                          type: const TextInputType.numberWithOptions(decimal: true)),
                    ),
                  ),
              ]),
          ],
        ),
      ]),
    ];
  }

  // Step 3
  List<Widget> send(AvailabilityController a) {
    final used = _columnGroups.values.expand((e) => e).toSet();
    final groups = {
      ..._columnGroups,
      'Other': [for (final c in a.columns) if (!used.contains(c['name'])) '${c['name']}'],
    };
    void all(bool value) {
      for (final c in a.columns) {
        c['selected'] = value;
      }
      a.changed();
    }

    final options = [for (final s in opts(a.catalog['sort_by'])) s];
    Widget line(String label, String value) => Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Row(children: [
            Text(label, style: _muted),
            const SizedBox(width: 12),
            Expanded(
                child: Text(value,
                    textAlign: TextAlign.end, style: const TextStyle(fontWeight: FontWeight.w700))),
          ]),
        );
    return [
      card('Arrange the list', [
        picker('Group by', opts(a.catalog['group_by']), {a.filter['group_by'] as String},
            (v) => a.set('group_by', v.first), empty: 'No grouping'),
        picker('Order', options, {a.filter['sort_by'] as String},
            (v) => a.set('sort_by', v.first), empty: 'Newest first'),
      ]),
      card('PDF columns', [
        Row(children: [
          TextButton(onPressed: () => all(true), child: const Text('Select all')),
          TextButton(onPressed: () => all(false), child: const Text('Clear')),
        ]),
        for (final g in groups.entries)
          if (a.columns.any((c) => g.value.contains(c['name']))) ...[
            Text(g.key, style: _muted),
            Wrap(spacing: 8, children: [
              for (final c in a.columns.where((c) => g.value.contains(c['name'])))
                chip('${c['label']}', c['selected'] == true, () {
                  c['selected'] = c['selected'] != true;
                  a.changed();
                }),
            ]),
            const SizedBox(height: 8),
          ],
      ]),
      card('Check and send', [
        line('Recipient', a.name.text.trim()),
        line('WhatsApp', '${a.code.text} ${a.phone.text}'),
        line('Companies', '${a.companyIds.length} selected'),
        line('Columns', '${a.columns.where((c) => c['selected'] == true).length} of ${a.columns.length}'),
        line('Format', 'Malaz360 branded, A2 landscape'),
        SwitchListTile.adaptive(
          contentPadding: EdgeInsets.zero,
          title: const Text('Send on WhatsApp'),
          subtitle: Text(a.whatsapp
              ? 'Sent to this number after the PDF is made'
              : 'The PDF is only created, not sent'),
          value: a.whatsapp,
          onChanged: (v) {
            a.whatsapp = v;
            a.changed();
          },
        ),
        if (a.lastPdf != null)
          OutlinedButton.icon(
              onPressed: () => openPdf(a.lastPdf!),
              icon: const Icon(CupertinoIcons.doc_text),
              label: const Text('Open last PDF')),
      ]),
    ];
  }

  Future<void> generate(AvailabilityController a) async {
    final summary = await a.generate();
    if (summary == null || !mounted) return;
    HapticFeedback.mediumImpact();
    final view = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (s) => SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 32),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Icon(CupertinoIcons.check_mark_circled_solid, size: 56, color: AppColors.success),
          const SizedBox(height: 12),
          const Text('Your PDF is ready',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          Text(summary, textAlign: TextAlign.center, style: _muted),
          const SizedBox(height: 20),
          FilledButton(onPressed: () => Navigator.pop(s, true), child: const Text('Open PDF')),
          TextButton(onPressed: () => Navigator.pop(s, false), child: const Text('Done')),
        ]),
      ),
    );
    if (view == true) await openPdf(a.lastPdf!);
  }

  @override
  Widget build(BuildContext context) {
    final a = context.watch<AvailabilityController>();
    final digits = a.phone.text.length;
    final ready = !a.loading &&
        !a.busy &&
        switch (step) {
          0 => a.name.text.trim().isNotEmpty && digits >= 7,
          1 => a.companyIds.isNotEmpty,
          _ => a.blocker == null && digits >= 7,
        };
    final total = a.preview?['total'];
    final count = a.counting
        ? 'Counting units…'
        : total == null
            ? null
            : '$total vacant units${truthy(a.preview?['truncated']) ? ', PDF capped at ${a.preview?['unit_count']}' : ''}';
    const titles = ['Recipient', 'Units', 'PDF and send'];

    return PopScope(
      canPop: step == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) go(step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Direct availability'),
          actions: [
            IconButton(onPressed: a.loadMeta, icon: const Icon(CupertinoIcons.refresh)),
            IconButton(
                onPressed: () => Navigator.push(context,
                    CupertinoPageRoute(builder: (_) => AvailabilityHistoryScreen(a))),
                icon: const Icon(CupertinoIcons.clock)),
          ],
        ),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(children: [
              Padding(
                padding: EdgeInsets.fromLTRB(Responsive.pagePadding(context), 12,
                    Responsive.pagePadding(context), 12),
                child: Row(children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: i < step ? () => go(i) : null,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 3),
                          child: Column(children: [
                            Container(
                                height: 5,
                                decoration: BoxDecoration(
                                    color: i <= step ? AppColors.goldDark : AppColors.border,
                                    borderRadius: BorderRadius.circular(5))),
                            const SizedBox(height: 6),
                            Text(titles[i],
                                style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: i == step ? FontWeight.w800 : FontWeight.w500,
                                    color: i == step ? AppColors.ink : AppColors.muted)),
                          ]),
                        ),
                      ),
                    ),
                ]),
              ),
              if (a.loading) const LinearProgressIndicator(minHeight: 2),
              Expanded(
                child: ListView(
                  key: ValueKey(step),
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.all(Responsive.pagePadding(context)),
                  children: [
                    if (a.error != null)
                      card('Something went wrong', [
                        Text(a.error!, style: const TextStyle(color: AppColors.danger)),
                      ]),
                    ...switch (step) { 0 => recipient(a), 1 => units(a), _ => send(a) },
                  ],
                ),
              ),
            ]),
          ),
        ),
        bottomNavigationBar: ColoredBox(
          color: AppColors.card,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                if (step > 0 && count != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(count, style: const TextStyle(fontWeight: FontWeight.w800)),
                  ),
                Row(children: [
                  if (step > 0) ...[
                    OutlinedButton(
                        onPressed: a.busy ? null : () => go(step - 1),
                        style: OutlinedButton.styleFrom(minimumSize: const Size(90, 50)),
                        child: const Text('Back')),
                    const SizedBox(width: 10),
                  ],
                  Expanded(
                    child: FilledButton(
                      onPressed: !ready ? null : () => step < 2 ? go(step + 1) : generate(a),
                      style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
                      child: a.busy
                          ? const CupertinoActivityIndicator()
                          : Text(step < 2
                              ? 'Continue'
                              : a.whatsapp ? 'Generate and send' : 'Generate PDF'),
                    ),
                  ),
                ]),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}