import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';

typedef Country = ({String name, String code});

// Loaded once per app run and shared by every screen.
Future<List<Country>>? _cache;

Future<List<Country>> _fetch(DioClient api) async {
  final res = await api.get(ApiConstants.countries);
  const pinned = ['+974', '+971', '+966', '+965', '+968', '+973', '+91'];
  int rank(Country c) => pinned.contains(c.code) ? pinned.indexOf(c.code) : pinned.length;
  String titleCase(String s) => s
      .toLowerCase()
      .split(' ')
      .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
      .join(' ');
  final list = <Country>[
    for (final c in (res['data'] as List).whereType<Map>())
      if ((int.tryParse('${c['phonecode']}') ?? 0) > 0)
        (name: titleCase('${c['name']}'), code: '+${c['phonecode']}'),
  ];
  list.sort((a, b) {
    final r = rank(a).compareTo(rank(b));
    return r != 0 ? r : a.name.compareTo(b.name);
  });
  return list;
}

/// Opens the searchable list. Returns the picked code, e.g. "+974".
Future<String?> pickCountryCode(BuildContext context, String selected) {
  FocusManager.instance.primaryFocus?.unfocus();
  final api = context.read<DioClient>();
  return showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => FractionallySizedBox(heightFactor: .9, child: _CountrySheet(api, selected)),
  );
}

/// Tappable field that shows the selected code.
class CountryCodeField extends StatelessWidget {
  const CountryCodeField({super.key, required this.value, required this.onChanged});
  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) => InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          final code = await pickCountryCode(context, value);
          if (code != null && context.mounted) onChanged(code);
        },
        child: InputDecorator(
          decoration: InputDecoration(
            labelText: 'Code',
            filled: true,
            fillColor: AppColors.background,
            border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Expanded(child: Text(value.isEmpty ? '—' : value, maxLines: 1)),
            const Icon(CupertinoIcons.chevron_down, size: 14, color: AppColors.muted),
          ]),
        ),
      );
}

class _CountrySheet extends StatefulWidget {
  const _CountrySheet(this.api, this.selected);
  final DioClient api;
  final String selected;
  @override
  State<_CountrySheet> createState() => _CountrySheetState();
}

class _CountrySheetState extends State<_CountrySheet> {
  late Future<List<Country>> future = _cache ??= _fetch(widget.api);
  String query = '';

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: CupertinoSearchTextField(
                placeholder: 'Search country or code',
                onChanged: (v) => setState(() => query = v.trim().toLowerCase())),
          ),
          Expanded(
            child: FutureBuilder<List<Country>>(
              future: future,
              builder: (context, s) {
                if (s.connectionState != ConnectionState.done) {
                  return const Center(child: CupertinoActivityIndicator());
                }
                if (s.hasError) {
                  return Center(
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${s.error}', textAlign: TextAlign.center),
                      TextButton(
                          onPressed: () => setState(() => future = _cache = _fetch(widget.api)),
                          child: const Text('Try again')),
                    ]),
                  );
                }
                final digits = query.replaceFirst('+', '');
                final list = s.data!
                    .where((c) =>
                        c.name.toLowerCase().contains(query) ||
                        (digits.isNotEmpty && c.code.substring(1).startsWith(digits)))
                    .toList();
                if (list.isEmpty) return const Center(child: Text('No country found'));
                return ListView.builder(
                  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final c = list[i];
                    final on = c.code == widget.selected;
                    return ListTile(
                      title: Text(c.name,
                          style: TextStyle(fontWeight: on ? FontWeight.w800 : FontWeight.w500)),
                      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                        Text(c.code, style: const TextStyle(fontSize: 15, color: AppColors.muted)),
                        if (on)
                          const Padding(
                            padding: EdgeInsets.only(left: 8),
                            child: Icon(CupertinoIcons.check_mark,
                                size: 18, color: AppColors.goldDark),
                          ),
                      ]),
                      onTap: () => Navigator.pop(context, c.code),
                    );
                  },
                );
              },
            ),
          ),
        ]),
      );
}