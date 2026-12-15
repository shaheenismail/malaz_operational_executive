import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/core/api_constants.dart';
import 'package:property_operation_executive_app/core/dio_client.dart';
import 'package:property_operation_executive_app/providers/availability_provider.dart';
import 'package:property_operation_executive_app/screens/building_tickets_screen.dart';
import 'package:property_operation_executive_app/widgets/availability_widgets.dart';
import 'package:property_operation_executive_app/widgets/country_code_field.dart';
import 'package:provider/provider.dart';

Future<T?> _sheet<T>(BuildContext context, Widget child) => showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(heightFactor: .9, child: child),
    );

/// Property details. Returns the chosen action: approve, reject or unpublish.
Future<String?> showDetails(BuildContext context, String companyId, Json row,
    {required bool pending}) {
  final future = context.read<DioClient>().finance(ApiConstants.financeDetails, companyId, {
    'fc_ap_publish_request_id': row['fc_ap_publish_request_id'],
    'agent_properties_id': row['agent_properties_id'],
  });
  return _sheet<String>(
    context,
    FutureBuilder<Map<String, dynamic>>(
      future: future,
      builder: (context, s) {
        if (s.hasError) return Center(child: Text('${s.error}'));
        final d = s.data;
        if (d == null) return const Center(child: CupertinoActivityIndicator());
        final p = d['property'] as Map? ?? {};
        final docs = maps(d['docs']);
        final images = [
          for (final i in maps(d['images']))
            if ((i['image_path'] ?? i['file_path']) != null)
              assetUrl('${i['image_path'] ?? i['file_path']}')
        ];
        Widget title(String t) => Padding(
            padding: const EdgeInsets.only(top: 18, bottom: 8), child: Text(t, style: bold));
        return ListView(padding: const EdgeInsets.fromLTRB(20, 0, 20, 24), children: [
          Text('${p['unit_code'] ?? row['unit_code'] ?? '—'}',
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          Text(
              [p['purpose_label'] ?? row['purpose'], p['area_name'] ?? row['area_name'], p['broker_company_name']]
                  .where((v) => '${v ?? ''}'.isNotEmpty)
                  .join(' · '),
              style: muted),
          if (maps(d['detail_fields']).isNotEmpty) title('Details'),
          for (final f in maps(d['detail_fields']))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(child: Text('${f['key']}', style: muted)),
                Expanded(child: SelectableText('${f['value'] ?? '—'}')),
              ]),
            ),
          if (images.isNotEmpty) ...[
            title('Images'),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final url in images)
                GestureDetector(
                  onTap: () => openPdf(url),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(url,
                        width: 104,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => const Icon(CupertinoIcons.photo, size: 48)),
                  ),
                ),
            ]),
          ],
          if (maps(d['amenities']).isNotEmpty) title('Amenities'),
          Wrap(spacing: 8, children: [
            for (final a in maps(d['amenities']))
              Chip(label: Text('${a['amenity_name'] ?? a['name'] ?? ''}')),
          ]),
          if (docs.isNotEmpty) title('Documents'),
          for (final doc in docs)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(CupertinoIcons.doc_text),
              title: Text('${doc['document_label'] ?? doc['doc_name'] ?? doc['name'] ?? 'Document'}'),
              onTap: (doc['document_path'] ?? doc['file_path']) == null
                  ? null
                  : () => openPdf(assetUrl('${doc['document_path'] ?? doc['file_path']}')),
            ),
          const SizedBox(height: 20),
          if (pending) ...[
            FilledButton(onPressed: () => Navigator.pop(context, 'approve'), child: const Text('Approve')),
            TextButton(onPressed: () => Navigator.pop(context, 'reject'), child: const Text('Reject')),
          ] else if (row['status'] == 'approved')
            OutlinedButton(
                onPressed: () => Navigator.pop(context, 'unpublish'), child: const Text('Unpublish')),
        ]);
      },
    ),
  );
}

Future<void> showBooking(BuildContext context, String companyId, Json row, {required bool hold}) async {
  final message = await _sheet<String>(context, _Booking(companyId, row, hold));
  if (message != null && context.mounted) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _Booking extends StatefulWidget {
  const _Booking(this.companyId, this.row, this.hold);
  final String companyId;
  final Json row;
  final bool hold;
  @override
  State<_Booking> createState() => _BookingState();
}

class _BookingState extends State<_Booking> {
  final form = <String, String>{'customer_country_code': '974', 'request_hold_hours': '24'};
  String? error;
  bool busy = false;

  Widget input(String key, String label, {TextInputType? type}) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: TextFormField(
          initialValue: form[key],
          keyboardType: type,
          decoration: InputDecoration(labelText: label, border: const OutlineInputBorder()),
          onChanged: (v) => form[key] = v.trim(),
        ),
      );

  Widget pick(String key, String label, IconData icon, Future<String?> Function() choose) => ListTile(
        contentPadding: EdgeInsets.zero,
        leading: Icon(icon),
        title: Text(label),
        trailing: Text(form[key] ?? 'Select'),
        onTap: () async {
          final value = await choose();
          if (value != null && mounted) setState(() => form[key] = value);
        },
      );

  Future<String?> date() async {
    final now = DateTime.now();
    final d = await showDatePicker(
        context: context, initialDate: now, firstDate: now, lastDate: DateTime(now.year + 2));
    return d?.toIso8601String().substring(0, 10);
  }

  Future<String?> time() async {
    final t = await showTimePicker(context: context, initialTime: TimeOfDay.now());
    return t == null
        ? null
        : '${'${t.hour}'.padLeft(2, '0')}:${'${t.minute}'.padLeft(2, '0')}';
  }

  Future<void> submit() async {
    if ((form['customer_name'] ?? '').isEmpty ||
        (widget.hold && (form['request_hold_hours'] ?? '').isEmpty)) {
      return setState(() => error = 'Fill in the fields marked *');
    }
    setState(() {
      busy = true;
      error = null;
    });
    final keys = [
      'customer_name', 'customer_lname', 'customer_country_code', 'customer_phoneno', 'customer_idno',
      ...widget.hold
          ? ['customer_citizenship', 'request_hold_hours']
          : ['viewing_prefdate', 'customer_time_from', 'customer_time_to'],
    ];
    try {
      final res = await context.read<DioClient>().finance(
          widget.hold ? ApiConstants.financeHoldBook : ApiConstants.financeViewBook,
          widget.companyId, {
        'agent_properties_id': widget.row['agent_properties_id'],
        for (final k in keys) k: form[k] ?? '',
        if (!widget.hold) 'qatar_idno': form['customer_idno'] ?? '',
      });
      if (mounted) Navigator.pop(context, '${res['message'] ?? res['msg'] ?? 'Request submitted'}');
    } catch (e) {
      if (mounted) {
        setState(() {
          error = '$e';
          busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ListView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 24 + MediaQuery.viewInsetsOf(context).bottom),
        children: [
          Text('${widget.hold ? 'Request hold' : 'Request view'}: ${widget.row['unit_code'] ?? ''}',
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 16),
          input('customer_name', 'First name *'),
          input('customer_lname', 'Last name'),
          Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            SizedBox(
              width: 108,
              child: CountryCodeField(
                  value: '+${form['customer_country_code']}',
                  onChanged: (v) =>
                      setState(() => form['customer_country_code'] = v.replaceAll('+', ''))),
            ),
            const SizedBox(width: 8),
            Expanded(child: input('customer_phoneno', 'Phone', type: TextInputType.phone)),
          ]),
          input('customer_idno', 'ID / QID'),
          if (widget.hold) ...[
            input('customer_citizenship', 'Citizenship'),
            input('request_hold_hours', 'Hold hours *', type: TextInputType.number),
          ] else ...[
            pick('viewing_prefdate', 'Preferred date', CupertinoIcons.calendar, date),
            pick('customer_time_from', 'Time from', CupertinoIcons.clock, time),
            pick('customer_time_to', 'Time to', CupertinoIcons.clock, time),
          ],
          if (error != null) Text(error!, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: busy ? null : submit,
              child: Text(busy ? 'Submitting…' : 'Submit to superadmin')),
        ],
      );
}