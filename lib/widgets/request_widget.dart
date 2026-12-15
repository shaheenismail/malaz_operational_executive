import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../providers/request_provider.dart';
import 'availability_widgets.dart';

class StatusBadge extends StatelessWidget {
  const StatusBadge(this.status, this.label, {super.key});
  final int status;
  final String label;

  Color get _color => status == 1
      ? AppColors.success
      : status == 2
          ? AppColors.danger
          : AppColors.goldDark;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: _color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                color: _color, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

/// Icon + text row. Renders nothing when [text] is empty.
class InfoLine extends StatelessWidget {
  const InfoLine(this.icon, this.text, {super.key, this.color});
  final IconData icon;
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    if (text.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text,
                style:
                    TextStyle(color: color ?? AppColors.ink, fontSize: 13.5)),
          ),
        ],
      ),
    );
  }
}

class RequestCard extends StatelessWidget {
  const RequestCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.status,
    required this.statusLabel,
    required this.children,
    this.more = const [],
    this.footer,
  });

  final String title, subtitle, statusLabel;
  final int status;
  final List<Widget> children, more;
  final Widget? footer;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Material(
          color: AppColors.card,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: AppColors.border)),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                    child: Text(title,
                        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800))),
                const SizedBox(width: 8),
                StatusBadge(status, statusLabel),
              ]),
              if (subtitle.isNotEmpty)
                Text(subtitle, style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              ...children,
              if (more.isNotEmpty)
                ExpansionTile(
                  title: const Text('More details', style: TextStyle(fontSize: 14)),
                  tilePadding: EdgeInsets.zero,
                  childrenPadding: const EdgeInsets.only(bottom: 10),
                  expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
                  shape: const Border(),
                  children: more,
                ),
              if (footer != null) ...[const SizedBox(height: 10), footer!],
            ]),
          ),
        ),
      );
}

/// Search, status tabs, filter sheet and infinite list for all three screens.
class RequestListView<T> extends StatefulWidget {
  const RequestListView({
    super.key,
    required this.data,
    required this.itemBuilder,
    this.filterLabels = defaultLabels,
    this.searchHint = 'Code, unit, building, customer',
  });

  final RequestListProvider<T> data;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final Map<String, String> filterLabels;
  final String searchHint;

  static const defaultLabels = {
    'property_company_id': 'Property company',
    'requester_type': 'Requester type',
    'broker_company_id': 'Broker company',
    'broker_agent_id': 'Broker agent',
    'corporate_user_id': 'Corporate user',
  };

  @override
  State<RequestListView<T>> createState() => _RequestListViewState<T>();
}

class _RequestListViewState<T> extends State<RequestListView<T>> {
  Timer? _debounce;
  RequestListProvider<T> get data => widget.data;

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  String _day(DateTime d) => d.toIso8601String().substring(0, 10);

  Future<void> _filters() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (!data.metaLoaded) await data.loadMeta();
    if (!mounted) return;
    var draft = {...data.filters};
    var from = data.from, to = data.to;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.background,
      builder: (s) => FractionallySizedBox(
        heightFactor: .85,
        child: StatefulBuilder(builder: (c, update) {
          Widget date(String label, DateTime value, ValueChanged<DateTime> set) =>
              CupertinoListTile(
                title: Text(label),
                additionalInfo: Text(_day(value)),
                trailing: const Icon(CupertinoIcons.calendar),
                onTap: () async {
                  final d = await showDatePicker(
                      context: c,
                      initialDate: value,
                      firstDate: DateTime(2018),
                      lastDate: DateTime(2100));
                  if (d != null) update(() => set(d));
                },
              );
          final type = draft['requester_type']?.value;
          return Column(children: [
            Expanded(
              child: ListView(children: [
                section('DATE RANGE', [
                  date('From', from, (d) => from = d),
                  date('To', to, (d) => to = d),
                ]),
                section('FILTERS', [
                  for (final f in widget.filterLabels.entries)
                    if (!(type == 'corporate' && f.key.startsWith('broker_')) &&
                        !(type == 'broker' && f.key == 'corporate_user_id'))
                      SelectRow(f.value, [
                        ('All', 'All'),
                        for (final o in data.optionsFor(f.key, draft)) ('${o.value}', o.label),
                      ], {'${draft[f.key]?.value ?? 'All'}'}, (v) {
                        update(() {
                          draft.remove(f.key);
                          if (f.key == 'broker_company_id') draft.remove('broker_agent_id');
                          if (v.first == 'corporate') {
                            draft.remove('broker_company_id');
                            draft.remove('broker_agent_id');
                          }
                          if (v.first == 'broker') draft.remove('corporate_user_id');
                          for (final o in data.optionsFor(f.key, draft)) {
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
                  TextButton(
                      onPressed: () => update(() {
                            draft = {};
                            to = DateTime.now();
                            from = to.subtract(Duration(days: data.defaultDays));
                          }),
                      child: const Text('Reset')),
                  const SizedBox(width: 12),
                  Expanded(
                      child: FilledButton(
                          onPressed: () => Navigator.pop(s, true), child: const Text('Apply'))),
                ]),
              ),
            ),
          ]);
        }),
      ),
    );
    if (ok == true) await data.apply(selected: draft, start: from, end: to);
  }

  @override
  Widget build(BuildContext context) => Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            Expanded(
              child: CupertinoSearchTextField(
                placeholder: widget.searchHint,
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 450),
                      () => data.apply(query: v.trim()));
                },
              ),
            ),
            const SizedBox(width: 8),
            Badge(
              isLabelVisible: data.filters.isNotEmpty,
              label: Text('${data.filters.length}'),
              child: IconButton.filledTonal(
                  onPressed: _filters,
                  icon: const Icon(CupertinoIcons.slider_horizontal_3)),
            ),
          ]),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          child: Row(children: [
            for (final s in RequestListProvider.statuses)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text('$s ${data.summary.count(s)}'),
                  selected: data.status == s,
                  showCheckmark: false,
                  onSelected: (_) => data.setStatus(s),
                ),
              ),
          ]),
        ),
        if (data.error != null)
          ListTile(
            title: Text(data.error!, style: const TextStyle(color: AppColors.danger)),
            trailing: TextButton(onPressed: data.init, child: const Text('Retry')),
          ),
        Expanded(
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) {
              if (n.metrics.axis == Axis.vertical &&
                  n.metrics.extentAfter < 300 &&
                  data.error == null) {
                data.loadMore();
              }
              return false;
            },
            child: RefreshIndicator.adaptive(
              onRefresh: data.refresh,
              child: ListView.builder(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(16),
                itemCount: data.items.length + 1,
                itemBuilder: (context, i) => i < data.items.length
                    ? widget.itemBuilder(context, data.items[i])
                    : Padding(
                        padding: const EdgeInsets.all(20),
                        child: data.loading
                            ? const CupertinoActivityIndicator()
                            : data.items.isEmpty
                                ? const Text('No requests found', textAlign: TextAlign.center)
                                : null,
                      ),
              ),
            ),
          ),
        ),
      ]);
}