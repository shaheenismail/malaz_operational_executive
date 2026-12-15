import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/request_model.dart';
import '../providers/request_provider.dart';
import '../services/request_service.dart';
import '../widgets/request_widget.dart';
import 'request_forms.dart';

class HoldRequestsScreen extends StatelessWidget {
  const HoldRequestsScreen({super.key});

  Future<void> _act(BuildContext context, HoldRequestProvider data, HoldRequest r, bool approve) async {
    var hours = int.tryParse(r.requestedHours) ?? 24;
    var startDate = DateTime.now();
    var startTime = const TimeOfDay(hour: 10, minute: 0);
    late DateTime endDate;
    late TimeOfDay endTime;
    // End = start + hours, recalculated whenever either changes.
    void recalc() {
      final end = DateTime(startDate.year, startDate.month, startDate.day, startTime.hour, startTime.minute)
          .add(Duration(hours: hours));
      endDate = end;
      endTime = TimeOfDay.fromDateTime(end);
    }

    recalc();
    final ok = await sheet(
      context,
      StatefulBuilder(
        builder: (c, update) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          title('${approve ? 'Approve' : 'Reject'} ${r.code}'),
          if (approve) ...[
            dateRow(c, 'Start date', startDate, (v) => update(() {
                  startDate = v;
                  recalc();
                })),
            timeRow(c, 'Start time', startTime, (v) => update(() {
                  startTime = v;
                  recalc();
                })),
            text('Hold hours', '$hours', (v) => update(() {
                  hours = int.tryParse(v) ?? 24;
                  recalc();
                }), number: true),
            dateRow(c, 'End date', endDate, (v) => update(() => endDate = v)),
            timeRow(c, 'End time', endTime, (v) => update(() => endTime = v)),
          ] else
            Text('${r.propertyName}\nRequested by ${r.requesterName}'),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(approve ? 'Approve hold' : 'Reject hold')),
        ]),
      ),
    );
    if (!ok) return;
    final error = await data.run(() => data.service.holdAction({
          'uniqueid': r.code,
          'status': approve ? '1' : '2',
          if (approve) ...{
            'approved_start_date': ymd(startDate),
            'approved_end_date': ymd(endDate),
            'approved_hold_hours': hours,
            'approved_start_time': hm(startTime),
            'approved_end_time': hm(endTime),
          },
        }));
    if (context.mounted) toast(context, error ?? 'Hold request ${approve ? 'approved' : 'rejected'}');
  }

  Widget _card(BuildContext context, HoldRequestProvider data, HoldRequest r) => RequestCard(
        title: r.propertyName,
        subtitle: r.subtitle,
        status: r.status,
        statusLabel: r.statusText,
        children: [
          InfoLine(Icons.tag, '${r.code} · Unit ${r.unitCode}'),
          InfoLine(Icons.person_outline, r.customerName),
          InfoLine(Icons.lock_clock_outlined,
              'Requested: ${r.holdDate.isEmpty ? '-' : r.holdDate}${r.requestedHours.isEmpty ? '' : ' · ${r.requestedHours} h'}'),
          if (r.approvedText.isNotEmpty)
            InfoLine(Icons.event_available_outlined, 'Approved: ${r.approvedText}',
                color: AppColors.success),
        ],
        more: [
          InfoLine(Icons.apartment, r.requesterText),
          InfoLine(Icons.phone_outlined, r.requesterPhone),
          InfoLine(Icons.phone_iphone, r.customerPhone.isEmpty ? '' : 'Customer ${r.customerPhone}'),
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
                        child: const Text('Approve'))),
              ]),
      );

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => HoldRequestProvider(c.read<RequestService>())..init(),
        child: Consumer<HoldRequestProvider>(
          builder: (context, data, _) => Scaffold(
            appBar: AppBar(title: const Text('Hold requests')),
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 700),
                child: RequestListView<HoldRequest>(
                    data: data, itemBuilder: (context, r) => _card(context, data, r)),
              ),
            ),
          ),
        ),
      );
}