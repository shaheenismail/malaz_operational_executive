import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/app_theme.dart';
import '../providers/availability_provider.dart' show Json, maps, truthy, assetUrl;
import '../providers/request_provider.dart';
import '../widgets/availability_widgets.dart';

String ymd(DateTime d) => d.toIso8601String().substring(0, 10);
String hm(TimeOfDay t) => '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';
TimeOfDay parseTime(dynamic v, int fallbackHour) {
  final p = '${v ?? ''}'.split(':');
  return TimeOfDay(
      hour: int.tryParse(p.first) ?? fallbackHour,
      minute: p.length > 1 ? int.tryParse(p[1]) ?? 0 : 0);
}

Future<bool> sheet(BuildContext context, Widget child) async =>
    await showModalBottomSheet<bool>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (s) => SingleChildScrollView(
            padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(s).bottom),
            child: child)) ==
    true;

void toast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

Widget title(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Text(text, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)));

Widget dateRow(BuildContext c, String label, DateTime value, ValueChanged<DateTime>? set) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(ymd(value), style: const TextStyle(fontSize: 15)),
      onTap: set == null
          ? null
          : () async {
              final d = await showDatePicker(
                  context: c, initialDate: value, firstDate: DateTime(2020), lastDate: DateTime(2100));
              if (d != null) set(d);
            },
    );

Widget timeRow(BuildContext c, String label, TimeOfDay value, ValueChanged<TimeOfDay> set) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(hm(value), style: const TextStyle(fontSize: 15)),
      onTap: () async {
        final t = await showTimePicker(context: c, initialTime: value);
        if (t != null) set(t);
      },
    );

Widget text(String label, String initial, ValueChanged<String> set,
        {bool number = false, bool locked = false}) =>
    Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextFormField(
        initialValue: initial,
        readOnly: locked,
        keyboardType: number ? const TextInputType.numberWithOptions(decimal: true) : null,
        maxLines: label == 'Remarks' ? 3 : 1,
        decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
        onChanged: set,
      ),
    );

/// Contract review: details, documents, accept, reject and reset.
class ContractReviewScreen extends StatefulWidget {
  const ContractReviewScreen(this.data, this.id, {super.key});
  final ContractApplicationProvider data;
  final int id;
  @override
  State<ContractReviewScreen> createState() => _ContractReviewState();
}

class _ContractReviewState extends State<ContractReviewScreen> {
  Json? d;
  String? error;
  String remarks = '';
  DateTime start = DateTime.now();
  DateTime end = DateTime(DateTime.now().year + 1, DateTime.now().month, DateTime.now().day);
  static const rates = {
    'comm_residential_sale': 'Residential sale %',
    'comm_residential_rent': 'Residential rent %',
    'comm_commercial_sale': 'Commercial sale %',
    'comm_commercial_rent': 'Commercial rent %',
  };
  final commission = <String, String>{};
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final res = await widget.data.service.contractDetails(widget.id);
      final live = res['live_contract'] as Map? ?? {};
      start = DateTime.tryParse('${live['contract_start_date']}') ?? start;
      end = DateTime.tryParse('${live['contract_end_date']}') ?? end;
      for (final k in rates.keys) {
        commission[k] = '${live[k] ?? 0}';
      }
      d = res;
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() {});
  }

  Future<void> act(String kind) async {
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (c) => CupertinoAlertDialog(
        title: Text('${kind[0].toUpperCase()}${kind.substring(1)} this contract?'),
        content: kind == 'reset'
            ? const Text('Broker access ends immediately and the PDF lock is cleared.')
            : null,
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: kind != 'accept',
              onPressed: () => Navigator.pop(c, true),
              child: const Text('Confirm')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => busy = true);
    final note = remarks.trim();
    final failure = await widget.data.run(() => kind == 'reset'
        ? widget.data.service.contractReset(widget.id, note)
        : widget.data.service.contractAction({
            'contract_apply_id': widget.id,
            'action': kind,
            if (kind == 'accept') ...{
              'contract_start_date': ymd(start),
              'contract_end_date': ymd(end),
              for (final k in rates.keys) k: num.tryParse(commission[k] ?? '') ?? 0,
              'remarks': note.isEmpty ? null : note,
            } else
              'remarks': note.isEmpty ? 'Rejected by Property Operation Executive' : note,
          }));
    if (!mounted) return;
    toast(context, failure ?? 'Done');
    if (failure == null) {
      Navigator.pop(context);
    } else {
      setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final a = d?['application'] as Map? ?? {};
    final live = d?['live_contract'] as Map?;
    final locked = truthy(d?['pdf_locked']);
    final history = maps(d?['history']);
    final pending = '${a['application_status']}' == '0';
    Widget head(String t) => Padding(
        padding: const EdgeInsets.only(top: 18, bottom: 6),
        child: Text(t, style: const TextStyle(fontWeight: FontWeight.w800)));
    Widget file(String label, dynamic url) => ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const Icon(CupertinoIcons.doc_text),
          title: Text(label),
          subtitle: '${url ?? ''}'.isEmpty ? const Text('Not uploaded') : null,
          onTap: '${url ?? ''}'.isEmpty ? null : () => openPdf(assetUrl('$url')),
        );
    return Scaffold(
      appBar: AppBar(title: const Text('Review application')),
      body: d == null
          ? Center(child: error == null ? const CupertinoActivityIndicator() : Text(error!))
          : SafeArea(
              child: ListView(padding: const EdgeInsets.all(20), children: [
                title('${a['broker_company_name'] ?? '—'}'),
                SelectableText('${a['broker_company_email'] ?? '—'}'),
                SelectableText('${a['broker_company_countrycode'] ?? ''} ${a['broker_company_phoneno'] ?? ''}'),
                Text('${a['broker_company_location'] ?? ''}'),
                head('Documents'),
                for (final doc in maps(a['documents'])) file('${doc['label']}', doc['url']),
                if ('${a['contract_pdf_url'] ?? ''}'.isNotEmpty)
                  file('Contract PDF', a['contract_pdf_url']),
                if (live != null)
                  Text(
                      'Current contract ${live['contract_start_date']} to ${live['contract_end_date']}'
                      '${locked ? '. Commissions and start date are locked because a PDF was generated.' : ''}',
                      style: const TextStyle(color: AppColors.muted)),
                if (history.length > 1) ...[
                  head('Previous applications'),
                  for (final h in history)
                    file('#${h['contract_apply_id']}  ${h['status_label'] ?? ''}  ${h['apply_date'] ?? ''}',
                        h['contract_pdf_url']),
                ],
                if (pending) ...[
                  head('Accept for ${a['property_company_name'] ?? 'property company'}'),
                  dateRow(context, 'Start date', start,
                      locked ? null : (v) => setState(() => start = v)),
                  dateRow(context, 'End date', end, (v) => setState(() => end = v)),
                  for (final e in rates.entries)
                    text(e.value, commission[e.key] ?? '0', (v) => commission[e.key] = v,
                        number: true, locked: locked),
                ] else
                  const SizedBox(height: 18),
                text('Remarks', remarks, (v) => remarks = v),
                if (pending) ...[
                  FilledButton(
                      onPressed: busy ? null : () => act('accept'), child: const Text('Accept')),
                  TextButton(
                      onPressed: busy ? null : () => act('reject'),
                      child: const Text('Reject', style: TextStyle(color: AppColors.danger))),
                ] else
                  OutlinedButton(
                      onPressed: busy ? null : () => act('reset'), child: const Text('Reset contract')),
              ]),
            ),
    );
  }
}