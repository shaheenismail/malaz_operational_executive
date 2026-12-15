import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/widgets/picker.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../models/global_listing_model.dart';

/// Bottom sheet with every Global search filter. Returns the new filters,
/// or null when dismissed.
Future<GlobalFilters?> showGlobalFilterSheet(
  BuildContext context, {
  required GlobalLookups lookups,
  required GlobalFilters current,
}) =>
    showModalBottomSheet<GlobalFilters>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (_) => _FilterSheet(lookups: lookups, current: current),
    );

class _FilterSheet extends StatefulWidget {
  const _FilterSheet({required this.lookups, required this.current});
  final GlobalLookups lookups;
  final GlobalFilters current;

  @override
  State<_FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<_FilterSheet> {
  late GlobalFilters _f = widget.current;
  late final _minPrice = TextEditingController(text: _f.minPrice);
  late final _maxPrice = TextEditingController(text: _f.maxPrice);
  late final _minSqm = TextEditingController(text: _f.minSqm);
  late final _maxSqm = TextEditingController(text: _f.maxSqm);

  @override
  void dispose() {
    _minPrice.dispose();
    _maxPrice.dispose();
    _minSqm.dispose();
    _maxSqm.dispose();
    super.dispose();
  }

  GlobalLookups get _l => widget.lookups;

  void _reset() {
    setState(() => _f = GlobalFilters(
        country: _l.defaultCountry, location: widget.current.location));
    for (final c in [_minPrice, _maxPrice, _minSqm, _maxSqm]) {
      c.clear();
    }
  }

  void _apply() => Navigator.pop(
      context,
      _f.copyWith(
        minPrice: _minPrice.text.trim(),
        maxPrice: _maxPrice.text.trim(),
        minSqm: _minSqm.text.trim(),
        maxSqm: _maxSqm.text.trim(),
      ));

  Future<void> _pickCountry() async {
    final picked = await showPicker(context, 'country', [
      for (final c in _l.countries)
        Option(
            c.value,
            c.count == null
                ? c.label
                : '${c.label} (${c.count})'),
    ]);
    if (picked != null) setState(() => _f = _f.copyWith(country: '${picked.value}'));
  }

  Widget _label(String text) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 8),
        child: Text(text,
            style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: AppColors.muted,
                letterSpacing: 0.3)),
      );

  Widget _chips(List<LookupOption> options, String selected,
          ValueChanged<String> onPick) =>
      Wrap(spacing: 8, runSpacing: 8, children: [
        for (final o in options)
          ChoiceChip(
            label: Text(o.label),
            selected: selected == o.value,
            onSelected: (_) => onPick(o.value),
          ),
      ]);

  Widget _range(TextEditingController a, TextEditingController b, String unit) =>
      Row(children: [
        Expanded(child: _numberField(a, 'Min $unit')),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 10),
          child: Text('–', style: TextStyle(color: AppColors.muted)),
        ),
        Expanded(child: _numberField(b, 'Max $unit')),
      ]);

  Widget _numberField(TextEditingController c, String hint) => TextField(
        controller: c,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        decoration: InputDecoration(
          hintText: hint,
          isDense: true,
          filled: true,
          fillColor: AppColors.background,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: const BorderSide(color: AppColors.border),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final transactions = [
      const LookupOption('', 'Buy or rent'),
      ..._l.transactions,
    ];
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(children: [
            const Expanded(
              child: Text('Filters',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
            ),
            TextButton(onPressed: _reset, child: const Text('Reset')),
          ]),
        ),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            children: [
              _label('COUNTRY'),
              InkWell(
                onTap: _pickCountry,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.border),
                  ),
                  child: Row(children: [
                    const Icon(CupertinoIcons.globe,
                        size: 18, color: AppColors.goldDark),
                    const SizedBox(width: 10),
                    Expanded(child: Text(_l.countryLabel(_f.country))),
                    const Icon(Icons.keyboard_arrow_down,
                        color: AppColors.muted),
                  ]),
                ),
              ),
              _label('BUY OR RENT'),
              _chips(transactions, _f.transaction,
                  (v) => setState(() => _f = _f.copyWith(transaction: v))),
              _label('TYPE'),
              _chips(_l.types, _f.type,
                  (v) => setState(() => _f = _f.copyWith(type: v))),
              _label('PROPERTY TYPE'),
              _chips(_l.subtypes, _f.subtype,
                  (v) => setState(() => _f = _f.copyWith(subtype: v))),
              _label('PRICE (USD)'),
              _range(_minPrice, _maxPrice, 'price'),
              _label('SIZE (M²)'),
              _range(_minSqm, _maxSqm, 'm²'),
              _label('MIN BEDROOMS'),
              _chips(_l.minBeds, _f.minBeds,
                  (v) => setState(() => _f = _f.copyWith(minBeds: v))),
              _label('MIN BATHROOMS'),
              _chips(_l.minBaths, _f.minBaths,
                  (v) => setState(() => _f = _f.copyWith(minBaths: v))),
              _label('SORT BY'),
              _chips(_l.sorts, _f.sort,
                  (v) => setState(() => _f = _f.copyWith(sort: v))),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14))),
                onPressed: _apply,
                child: const Text('Show results',
                    style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}