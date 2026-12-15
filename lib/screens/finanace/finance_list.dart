import 'dart:async';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/core/api_constants.dart';
import 'package:property_operation_executive_app/core/app_theme.dart';
import 'package:property_operation_executive_app/core/dio_client.dart';
import 'package:property_operation_executive_app/providers/availability_provider.dart';
import 'package:property_operation_executive_app/screens/building_tickets_screen.dart';
import 'package:provider/provider.dart';
import 'finance_sheets.dart';

/// One list for approvals, published properties and view / hold requests.
class FinanceList extends StatefulWidget {
  const FinanceList(this.companyId, this.kind, {super.key});
  final String companyId, kind;
  @override
  State<FinanceList> createState() => _FinanceListState();
}

class _FinanceListState extends State<FinanceList> {
  late final DioClient api = context.read<DioClient>();
  List<Json> rows = [];
  final selected = <int>{};
  String keyword = '', status = 'All', type = 'view';
  String? error;
  int start = 0, size = 50, total = 0, _run = 0;
  bool loading = true, busy = false;
  Timer? _debounce;

  bool get access => widget.kind == 'access';
  bool get pending => widget.kind == 'pending';
  int idOf(Json r) => int.tryParse('${r['fc_ap_publish_request_id']}') ?? 0;
  bool selectable(Json r) => pending || (!access && r['status'] == 'approved');

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  Future<void> load() async {
    final run = ++_run;
    setState(() {
      loading = true;
      error = null;
      selected.clear();
    });
    try {
      final path = pending
          ? ApiConstants.financePending
          : !access
              ? ApiConstants.financePublished
              : type == 'view' ? ApiConstants.financeViewList : ApiConstants.financeHoldList;
      final res = await api.finance(path, widget.companyId, {
        'keyword': keyword,
        if (access) ...{'status': status, 'accept_type': status},
        'Filter': {'row_start': start, 'no_of_result': size, if (!pending) 'status': status},
      });
      if (!mounted || run != _run) return;
      rows = maps(res['data']);
      total = int.tryParse('${res['total_records']}') ?? 0;
    } catch (e) {
      if (!mounted || run != _run) return;
      error = '$e';
      rows = [];
    }
    setState(() => loading = false);
  }

  /// Reload from the first page after a filter change.
  void restart() {
    start = 0;
    load();
  }

  void toast(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  /// action: approve, reject or unpublish.
  Future<void> act(String action, List<int> ids) async {
    if (ids.isEmpty || busy) return;
    var note = '';
    final reject = action == 'reject';
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: Text('${action[0].toUpperCase()}${action.substring(1)} ${ids.length} request(s)?'),
        content: reject
            ? Padding(
                padding: const EdgeInsets.only(top: 12),
                child: CupertinoTextField(
                    placeholder: 'Review note (optional)',
                    maxLines: 3,
                    onChanged: (v) => note = v),
              )
            : Text(action == 'approve'
                ? 'They will be published to Al Jazeera.'
                : 'They will be removed from Al Jazeera.'),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: action != 'approve',
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Confirm')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => busy = true);
    try {
      final path = reject
          ? ApiConstants.financeReject
          : action == 'approve' ? ApiConstants.financeApprove : ApiConstants.financeUnpublish;
      final res = await api.finance(path, widget.companyId,
          {'fc_ap_publish_request_ids': ids, if (reject) 'review_note': note});
      toast('${res['message'] ?? res['msg'] ?? 'Done'}');
      if (mounted) await load();
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget button(String label, VoidCallback onTap, {bool danger = false}) => OutlinedButton(
        onPressed: busy ? null : onTap,
        style: danger ? OutlinedButton.styleFrom(foregroundColor: AppColors.danger) : null,
        child: Text(label),
      );

  Widget publishCard(Json r) {
    final id = idOf(r);
    final published = r['status'] == 'approved';
    return panel([
      Row(children: [
        if (selectable(r))
          Checkbox(
              value: selected.contains(id),
              onChanged: (v) => setState(() => v! ? selected.add(id) : selected.remove(id))),
        Expanded(child: Text('${r['unit_code'] ?? '—'}', style: bold)),
        if (!pending)
          pill(published ? 'Published' : '${r['status']}',
              published ? AppColors.success : AppColors.goldDark),
      ]),
      Text('${r['purpose'] ?? r['property_type'] ?? ''} · ${r['area_name'] ?? '—'}', style: muted),
      Text('Agent: ${r['broker_name'] ?? '—'}'),
      Text('Broker company: ${r['broker_company_name'] ?? '—'}'),
      Text(shortDate(pending ? r['created_at'] : r['reviewed_at'] ?? r['updated_at'] ?? r['created_at']),
          style: muted),
      const SizedBox(height: 8),
      Wrap(spacing: 8, children: [
        button('Details', () async {
          final action = await showDetails(context, widget.companyId, r, pending: pending);
          if (action != null) act(action, [id]);
        }),
        if (pending) ...[
          button('Approve', () => act('approve', [id])),
          button('Reject', () => act('reject', [id]), danger: true),
        ] else if (published) ...[
          button('Request view', () => showBooking(context, widget.companyId, r, hold: false)),
          button('Request hold', () => showBooking(context, widget.companyId, r, hold: true)),
          button('Unpublish', () => act('unpublish', [id]), danger: true),
        ],
      ]),
    ]);
  }

  Widget accessCard(Json r) {
    final s = int.tryParse('${r['status']}');
    final hold = type == 'hold';
    return panel([
      Row(children: [
        Expanded(child: Text('${r['fc_ap_viewcode'] ?? r['fc_ap_holdcode'] ?? '—'}', style: bold)),
        pill(
            s == 0 ? 'Pending' : s == 1 ? 'Approved' : s == 2 ? 'Rejected' : '${r['status']}',
            s == 1 ? AppColors.success : s == 2 ? AppColors.danger : AppColors.goldDark),
      ]),
      Text('Unit ${r['unit_code'] ?? '—'}  ${r['purpose'] ?? ''}'),
      Text('${r['customer_name'] ?? '—'}'),
      SelectableText('${r['customer_country_code'] ?? ''}${r['customer_phoneno'] ?? ''}'),
      Text(hold
          ? 'Hours: ${r['request_hold_hours'] ?? r['approved_hold_hours'] ?? '—'}'
          : 'Preferred date: ${r['customer_prefdate'] ?? r['visit_apr_date'] ?? '—'}'),
      Text('Submitted ${shortDate(r['created_at'] ?? r['visit_date'] ?? r['hold_date'])}', style: muted),
    ]);
  }

  Widget menu<T>(T value, Map<T, String> items, ValueChanged<T> onChanged) => DropdownButton<T>(
        value: value,
        underline: const SizedBox(),
        items: [for (final e in items.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) => onChanged(v as T),
      );

  @override
  Widget build(BuildContext context) {
    final pickable = [for (final r in rows) if (selectable(r)) idOf(r)];
    return Column(children: [
      Expanded(
        child: RefreshIndicator.adaptive(
          onRefresh: load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.all(16),
            children: [
              if (access) ...[
                CupertinoSlidingSegmentedControl<String>(
                  groupValue: type,
                  children: const {'view': Text('View'), 'hold': Text('Hold')},
                  onValueChanged: (v) {
                    type = v!;
                    restart();
                  },
                ),
                const SizedBox(height: 10),
              ],
              CupertinoSearchTextField(
                placeholder: access ? 'Unit, customer, code' : 'Unit, agent, broker',
                onChanged: (v) {
                  _debounce?.cancel();
                  _debounce = Timer(const Duration(milliseconds: 350), () {
                    keyword = v;
                    restart();
                  });
                },
              ),
              Wrap(spacing: 16, crossAxisAlignment: WrapCrossAlignment.center, children: [
                if (!pending)
                  menu<String>(
                      status,
                      access
                          ? const {'All': 'All status', '0': 'Pending', '1': 'Approved', '2': 'Rejected'}
                          : const {
                              'All': 'Published + unpublished',
                              'approved': 'Published',
                              'unpublished': 'Unpublished'
                            }, (v) {
                    status = v;
                    restart();
                  }),
                menu<int>(size, const {25: '25 / page', 50: '50 / page', 100: '100 / page'}, (v) {
                  size = v;
                  restart();
                }),
                if (pickable.isNotEmpty)
                  TextButton(
                    onPressed: () => setState(() => selected.length == pickable.length
                        ? selected.clear()
                        : selected.addAll(pickable)),
                    child: Text(selected.length == pickable.length ? 'Clear selection' : 'Select all'),
                  ),
              ]),
              if (error != null) Text(error!, style: const TextStyle(color: AppColors.danger)),
              if (loading) const CupertinoActivityIndicator(),
              if (!loading && rows.isEmpty && error == null)
                Padding(
                    padding: const EdgeInsets.all(32),
                    child: Text(
                        access ? 'No $type requests. Create them from Published.' : 'Nothing found',
                        textAlign: TextAlign.center)),
              if (!loading)
                for (final r in rows) access ? accessCard(r) : publishCard(r),
              Row(children: [
                Expanded(child: Text('$total total', style: muted)),
                button('Previous', () {
                  if (start == 0 || loading) return;
                  start = (start - size).clamp(0, total);
                  load();
                }),
                const SizedBox(width: 8),
                button('Next', () {
                  if (start + size >= total || loading) return;
                  start += size;
                  load();
                }),
              ]),
            ],
          ),
        ),
      ),
      if (selected.isNotEmpty)
        Padding(
          padding: const EdgeInsets.all(12),
          child: Row(children: [
            Expanded(child: Text('${selected.length} selected', style: bold)),
            if (pending) ...[
              button('Reject', () => act('reject', [...selected]), danger: true),
              const SizedBox(width: 8),
              FilledButton(
                  onPressed: busy ? null : () => act('approve', [...selected]),
                  child: const Text('Approve')),
            ] else
              button('Unpublish', () => act('unpublish', [...selected]), danger: true),
          ]),
        ),
    ]);
  }
}