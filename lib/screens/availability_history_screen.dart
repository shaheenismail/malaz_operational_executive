import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../providers/availability_provider.dart';
import '../widgets/availability_widgets.dart';

String _join(dynamic v) => v is List && v.isNotEmpty ? v.join(', ') : '—';

class AvailabilityHistoryScreen extends StatelessWidget {
  const AvailabilityHistoryScreen(this.a, {super.key});
  final AvailabilityController a;

  Future<void> _details(BuildContext context, dynamic id) => showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        builder: (_) {
          final future = a.details(id);
          return FutureBuilder<Json>(
            future: future,
            builder: (_, s) {
              if (s.hasError) return Center(child: Text('${s.error}'));
              final d = s.data;
              if (d == null) return const Center(child: CupertinoActivityIndicator());
              Widget row(String t, String v) => ListTile(title: Text(t), subtitle: Text(v));
              return ListView(children: [
                row('When', '${d['created_at'] ?? '—'}'),
                row('Broker', '${d['broker_company_name'] ?? '—'}'),
                row('Property companies', _join(d['property_company_names'])),
                row('Columns', _join([for (final c in maps(d['columns'])) c['label']])),
                for (final r in maps(d['recipient_details']))
                  row('${r['name'] ?? 'Recipient'}',
                      '${r['to'] ?? '${r['country_code'] ?? ''}${r['phone_no'] ?? ''}'}'),
                for (final w in maps(d['whatsapp_results']))
                  row('WhatsApp · ${w['name'] ?? w['to'] ?? '—'}',
                      truthy(w['ok']) ? 'Sent' : '${w['error'] ?? 'Failed'}'),
                if (d['pdf_url'] != null)
                  TextButton(
                      onPressed: () => openPdf(assetUrl('${d['pdf_url']}')),
                      child: const Text('Open PDF')),
              ]);
            },
          );
        },
      );

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Send history')),
        body: ListenableBuilder(
          listenable: a,
          builder: (context, _) => RefreshIndicator.adaptive(
            onRefresh: a.loadHistory,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                if (a.history.isEmpty)
                  const Padding(
                      padding: EdgeInsets.all(48), child: Center(child: Text('No sends yet'))),
                for (final h in a.history)
                  section('${h['created_at'] ?? ''}', [
                    CupertinoListTile(
                      title: Text(a.manual
                          ? _join(h['property_company_names'])
                          : '${h['broker_company_name'] ?? '—'}'),
                      subtitle: Text('${h['unit_count'] ?? 0} units · '
                          '${truthy(h['send_whatsapp']) ? '${h['whatsapp_ok_count'] ?? 0} sent, ${h['whatsapp_fail_count'] ?? 0} failed' : 'Download only'}'),
                      trailing: h['pdf_url'] == null
                          ? null
                          : CupertinoButton(
                              padding: EdgeInsets.zero,
                              onPressed: () => openPdf(assetUrl('${h['pdf_url']}')),
                              child: const Icon(CupertinoIcons.arrow_down_doc),
                            ),
                      onTap: () => _details(context, h['poe_availability_pdf_send_id']),
                    ),
                  ]),
                if (a.historyTotal > a.history.length)
                  Center(child: Text('Showing ${a.history.length} of ${a.historyTotal}')),
              ],
            ),
          ),
        ),
      );
}