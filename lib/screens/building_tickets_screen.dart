import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart' show Json, maps, truthy;

const muted = TextStyle(fontSize: 13, color: AppColors.muted);
const bold = TextStyle(fontSize: 16, fontWeight: FontWeight.w800);

String shortDate(dynamic v) {
  final s = '${v ?? ''}'.replaceFirst('T', ' ');
  return s.length > 16 ? s.substring(0, 16) : s;
}

Widget pill(String text, Color color) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: .12), borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: color)),
    );

Widget statusPill(String s) => pill(
    s == 'ongoing' ? 'Awaiting verify' : s == 'closed' ? 'Closed' : 'Open',
    s == 'closed' ? AppColors.success : s == 'ongoing' ? AppColors.goldDark : AppColors.danger);

Widget panel(List<Widget> children, {VoidCallback? onTap}) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppColors.card,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: AppColors.border)),
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
          ),
        ),
      ),
    );

class BuildingTicketsScreen extends StatefulWidget {
  const BuildingTicketsScreen({super.key});
  @override
  State<BuildingTicketsScreen> createState() => _TicketsState();
}

class _TicketsState extends State<BuildingTicketsScreen> {
  String status = 'active', query = '';
  List<Json> rows = [];
  String? error;
  bool loading = true;
  int _run = 0;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final run = ++_run;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await context
          .read<DioClient>()
          .post(ApiConstants.ticketList, {'status': status, 'q': query});
      if (!mounted || run != _run) return;
      rows = maps(res['data']);
    } catch (e) {
      if (!mounted || run != _run) return;
      error = '$e';
    }
    setState(() => loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Correction tickets')),
        body: RefreshIndicator.adaptive(
          onRefresh: load,
          child: ListView(padding: const EdgeInsets.all(16), children: [
            CupertinoSearchTextField(
                placeholder: 'Ticket, unit, building or company',
                onSubmitted: (v) {
                  query = v.trim();
                  load();
                }),
            const SizedBox(height: 10),
            Wrap(spacing: 8, children: [
              for (final s in const ['active', 'open', 'ongoing', 'closed', 'all'])
                ChoiceChip(
                    label: Text(s[0].toUpperCase() + s.substring(1)),
                    selected: status == s,
                    showCheckmark: false,
                    onSelected: (_) {
                      status = s;
                      load();
                    }),
            ]),
            const SizedBox(height: 12),
            if (loading) const CupertinoActivityIndicator(),
            if (error != null || (!loading && rows.isEmpty))
              Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(error ?? 'No tickets for this filter', textAlign: TextAlign.center)),
            for (final r in rows)
              panel([
                Row(children: [
                  Expanded(child: Text('${r['ticket_code']}', style: bold)),
                  statusPill('${r['status']}'),
                ]),
                Text('${r['subject'] ?? ''}'),
                Text('${r['property_name'] ?? '—'}, ${r['property_company_name'] ?? '—'}',
                    style: muted),
                Text(
                    '${r['unit_label'] ?? r['type_name'] ?? 'Building level'} ${r['unitcode'] ?? ''}',
                    style: muted),
                const Divider(),
                Text('${r['last_message'] ?? '—'}', maxLines: 2, overflow: TextOverflow.ellipsis),
                Text(
                    '${r['last_author_name'] ?? r['poe_name'] ?? ''} · ${shortDate(r['last_message_at'] ?? r['opened_at'])}',
                    style: muted),
              ], onTap: () async {
                await Navigator.push(
                    context,
                    CupertinoPageRoute(
                        builder: (_) => TicketThreadScreen(
                            int.parse('${r['poe_building_ticket_id']}'))));
                if (mounted) load();
              }),
          ]),
        ),
      );
}

class TicketThreadScreen extends StatefulWidget {
  const TicketThreadScreen(this.id, {super.key});
  final int id;
  @override
  State<TicketThreadScreen> createState() => _ThreadState();
}

class _ThreadState extends State<TicketThreadScreen> {
  late final DioClient api = context.read<DioClient>();
  final reply = TextEditingController();
  Json? data;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    reply.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final res = await api.post(ApiConstants.ticketThread, {'poe_building_ticket_id': widget.id});
      if (mounted) {
        setState(() {
          data = res;
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  Future<bool> act(String path, [Json extra = const {}]) async {
    setState(() => busy = true);
    var ok = false;
    try {
      final res = await api.post(path, {'poe_building_ticket_id': widget.id, ...extra});
      ok = true;
      await load();
      toast('${res['message'] ?? 'Done'}');
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => busy = false);
    return ok;
  }

  void toast(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> send() async {
    final text = reply.text.trim();
    if (text.isEmpty) return;
    if (await act(ApiConstants.ticketReply, {'message': text})) reply.clear();
  }

  @override
  Widget build(BuildContext context) {
    final ticket = data?['ticket'] as Map?;
    final status = '${ticket?['status']}';
    final closed = status == 'closed';
    Widget action(String label, VoidCallback? onTap) => Padding(
          padding: const EdgeInsets.only(right: 8),
          child: OutlinedButton(onPressed: busy ? null : onTap, child: Text(label)),
        );
    return Scaffold(
      appBar: AppBar(title: Text('${ticket?['ticket_code'] ?? 'Ticket'}')),
      body: ticket == null
          ? Center(child: error == null ? const CupertinoActivityIndicator() : Text(error!))
          : SafeArea(
              child: Column(children: [
                Expanded(
                  child: ListView(padding: const EdgeInsets.all(16), children: [
                    panel([
                      Row(children: [
                        Expanded(child: Text('${ticket['subject'] ?? ''}', style: bold)),
                        statusPill(status),
                      ]),
                      Text('Opened ${shortDate(ticket['opened_at'])} by ${ticket['poe_name'] ?? ''}',
                          style: muted),
                      if (ticket['closed_at'] != null)
                        Text(
                            'Closed ${shortDate(ticket['closed_at'])} by ${ticket['closed_by_name'] ?? 'executive'}',
                            style: muted),
                      const SizedBox(height: 8),
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(children: [
                          if (closed)
                            action('Reopen', () => act(ApiConstants.ticketStatus, {'status': 'open'}))
                          else ...[
                            if (status != 'open')
                              action('Send back', () => act(ApiConstants.ticketStatus, {'status': 'open'})),
                            if (status != 'ongoing')
                              action('Awaiting verify',
                                  () => act(ApiConstants.ticketStatus, {'status': 'ongoing'})),
                            action(
                                'Close ticket',
                                truthy(data!['can_close'])
                                    ? () => act(ApiConstants.ticketClose)
                                    : null),
                          ],
                        ]),
                      ),
                      if (!closed && !truthy(data!['can_close']) && data!['close_block_reason'] != null)
                        Text('${data!['close_block_reason']}', style: muted),
                    ]),
                    for (final m in maps(data!['messages']))
                      Align(
                        alignment: m['author_role'] == 'executive'
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          constraints: const BoxConstraints(maxWidth: 420),
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                              color: m['author_role'] == 'executive' ? AppColors.beige : AppColors.card,
                              borderRadius: BorderRadius.circular(16)),
                          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text('${m['author_name'] ?? m['author_role'] ?? ''}',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
                            Text('${m['body'] ?? ''}'),
                            Text(shortDate(m['created_at']), style: muted),
                          ]),
                        ),
                      ),
                  ]),
                ),
                if (!closed)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Row(children: [
                      Expanded(
                        child: CupertinoTextField(
                            controller: reply,
                            placeholder: 'Reply to data entry',
                            minLines: 1,
                            maxLines: 4,
                            padding: const EdgeInsets.all(12)),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filled(
                          onPressed: busy ? null : send,
                          icon: const Icon(CupertinoIcons.arrow_up)),
                    ]),
                  ),
              ]),
            ),
    );
  }
}