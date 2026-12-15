import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/request_model.dart';
import '../providers/request_provider.dart';
import '../services/request_service.dart';
import '../widgets/request_widget.dart';
import 'request_forms.dart';

class ViewRequestsScreen extends StatelessWidget {
  const ViewRequestsScreen({super.key});

  Future<void> _act(BuildContext context, ViewRequestProvider data, ViewRequest r, bool accept) async {
    var date = DateTime.tryParse('${r.raw['customer_prefdate']}') ?? DateTime.now();
    if (date.year < 2000) date = DateTime.now();
    var start = parseTime(r.raw['customer_time_from'], 10);
    var end = parseTime(r.raw['customer_time_to'], 11);
    var door = '${r.raw['door_no'] ?? ''}';
    var remark = '';
    final ok = await sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          title('${accept ? 'Accept' : 'Reject'} ${r.code}'),
          if (accept) ...[
            dateRow(c, 'Visit date', date, (v) => update(() => date = v)),
            timeRow(c, 'Start time', start, (v) => update(() => start = v)),
            timeRow(c, 'End time', end, (v) => update(() => end = v)),
            text('Door number', door, (v) => door = v),
          ] else
            text('Remarks', remark, (v) => remark = v),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(accept ? 'Accept request' : 'Reject request')),
        ]),
      ),
    );
    if (!ok) return;
    final error = await data.run(() => data.service.viewAction({
          'uniqueid': r.code,
          'status': accept ? 'Yes' : 'No',
          if (accept) ...{
            'visit_apr_date': ymd(date),
            'visit_start_time': hm(start),
            'visit_end_time': hm(end),
            'door_no': door.trim().isEmpty ? null : door.trim(),
          } else
            'reject_remark':
                remark.trim().isEmpty ? 'Rejected by Property Operation Executive' : remark.trim(),
        }));
    if (context.mounted) toast(context, error ?? 'View request ${accept ? 'accepted' : 'rejected'}');
  }

  Widget _card(BuildContext context, ViewRequestProvider data, ViewRequest r) => RequestCard(
        title: r.propertyName,
        subtitle: r.subtitle,
        status: r.status,
        statusLabel: r.statusText,
        children: [
          InfoLine(Icons.tag, '${r.code} · Unit ${r.unitCode}'),
          InfoLine(Icons.person_outline, r.customerName),
          InfoLine(Icons.event_outlined, r.preferred.isEmpty ? '' : 'Preferred: ${r.preferred}'),
          if (r.status == 1)
            InfoLine(Icons.event_available_outlined,
                'Approved: ${r.approved}${r.doorNo.isEmpty ? '' : ' · Door ${r.doorNo}'}',
                color: AppColors.success),
          if (r.status == 2) InfoLine(Icons.info_outline, r.rejectRemark, color: AppColors.danger),
        ],
        more: [
          InfoLine(Icons.apartment, r.requesterText),
          InfoLine(Icons.phone_outlined, r.requesterPhone),
          InfoLine(Icons.phone_iphone, r.customerPhone.isEmpty ? '' : 'Customer ${r.customerPhone}'),
          InfoLine(Icons.schedule, r.requestedOn.isEmpty ? '' : 'Requested on ${r.requestedOn}'),
          if (r.hasDocument) const InfoLine(Icons.attach_file, 'Document attached'),
        ],
        footer: !r.isPending
            ? null
            : Row(children: [
                Expanded(
                    child: OutlinedButton(
                        onPressed: data.acting ? null : () => _act(context, data, r, false),
                        child: const Text('Reject'))),
                const SizedBox(width: 10),
                Expanded(
                    child: FilledButton(
                        onPressed: data.acting ? null : () => _act(context, data, r, true),
                        child: const Text('Accept'))),
              ]),
      );

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => ViewRequestProvider(c.read<RequestService>())..init(),
        child: Consumer<ViewRequestProvider>(
          builder: (context, data, _) => Scaffold(
            appBar: AppBar(title: const Text('View requests')),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: RequestListView<ViewRequest>(
                    data: data, itemBuilder: (context, r) => _card(context, data, r)),
              ),
            ),
          ),
        ),
      );
}