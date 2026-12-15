import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart' show Json, maps;
import 'building_tickets_screen.dart';

class BuildingReviewScreen extends StatefulWidget {
  const BuildingReviewScreen(this.buildingId, {super.key});
  final int buildingId;
  @override
  State<BuildingReviewScreen> createState() => _ReviewState();
}

class _ReviewState extends State<BuildingReviewScreen> {
  late final DioClient api = context.read<DioClient>();
  Json? data;
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final res = await api.post(ApiConstants.buildingReview, {'v2_building_id': widget.buildingId});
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

  void toast(String text) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> openThread(dynamic id) async {
    await Navigator.push(
        context, CupertinoPageRoute(builder: (_) => TicketThreadScreen(int.parse('$id'))));
    if (mounted) load();
  }

  Future<void> verify(Json unit) async {
    setState(() => busy = true);
    try {
      final res = await api.post(ApiConstants.unitVerify, {'v2_unit_id': unit['v2_unit_id']});
      toast('${res['message'] ?? 'Unit type verified'}');
      await load();
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Future<void> correction(Json unit) async {
    final label = [unit['type_name'], unit['unitcode']].where((v) => '${v ?? ''}'.isNotEmpty).join(' · ');
    final subject = TextEditingController(text: 'Unit type mismatch · $label');
    var message = '';
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (s) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(s).bottom),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          const Text('Send for correction', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          CupertinoTextField(controller: subject, padding: const EdgeInsets.all(12)),
          const SizedBox(height: 10),
          CupertinoTextField(
              placeholder: 'What needs to be fixed?',
              maxLines: 4,
              padding: const EdgeInsets.all(12),
              onChanged: (v) => message = v),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(s, true), child: const Text('Open ticket')),
        ]),
      ),
    );
    if (ok != true || !mounted) return;
    if (message.trim().isEmpty) return toast('Enter a message for data entry');
    setState(() => busy = true);
    try {
      final res = await api.post(ApiConstants.ticketOpen, {
        'v2_building_id': widget.buildingId,
        'v2_unit_id': unit['v2_unit_id'],
        'subject': subject.text.trim(),
        'message': message.trim(),
      });
      toast('${res['message'] ?? 'Ticket opened'}');
      await load();
    } catch (e) {
      toast('$e');
    }
    if (mounted) setState(() => busy = false);
  }

  Widget unitCard(Json u) {
    final state = '${u['review_state']}';
    return panel([
      Row(children: [
        Expanded(child: Text('${u['type_name'] ?? '—'}', style: bold)),
        state == 'verified'
            ? pill('Verified', AppColors.success)
            : pill(state == 'stale' ? 'Changed' : 'Not verified', AppColors.goldDark),
      ]),
      Text('${u['unitcode'] ?? '—'}', style: muted),
      const SizedBox(height: 8),
      Text('${u['unit_vacant'] ?? 0} of ${u['unit_count'] ?? 0} available · Price ${u['price'] ?? '—'}'),
      Text('Updated ${shortDate(u['data_as_of'] ?? u['updated_at'])}', style: muted),
      if (u['latest_verified_by'] != null)
        Text('Verified by ${u['latest_verified_by']}, ${shortDate(u['latest_verified_at'])}', style: muted),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: OutlinedButton(
            onPressed: busy
                ? null
                : () => u['open_ticket_id'] != null ? openThread(u['open_ticket_id']) : correction(u),
            child: Text(u['open_ticket_id'] != null ? 'View ${u['open_ticket_code']}' : 'Correction'),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(child: FilledButton(onPressed: busy ? null : () => verify(u), child: const Text('Verify'))),
      ]),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final d = data;
    final b = d?['building'] as Map? ?? {};
    final units = maps(d?['available_units']);
    // Active tickets, plus the latest one so closed tickets can be reopened.
    final tickets = {
      for (final t in [...maps(d?['active_tickets']), if (d?['latest_ticket'] is Map) Json.from(d!['latest_ticket'] as Map)])
        t['poe_building_ticket_id']: t
    }.values;
    return Scaffold(
      appBar: AppBar(title: Text('${b['property_name'] ?? 'Building review'}')),
      body: d == null
          ? Center(child: error == null ? const CupertinoActivityIndicator() : Text(error!))
          : RefreshIndicator.adaptive(
              onRefresh: load,
              child: ListView(padding: const EdgeInsets.all(16), children: [
                Text(
                    [b['property_company_name'], b['area_name'], if (b['zone'] != null) 'Zone ${b['zone']}',
                      if (b['street'] != null) 'St ${b['street']}', if (b['building_no'] != null) 'No ${b['building_no']}']
                        .where((v) => '${v ?? ''}'.isNotEmpty)
                        .join(', '),
                    style: muted),
                Text(
                    '${units.length} unit types available · ${maps(d['active_tickets']).length} active tickets\nInventory updated ${shortDate(d['data_as_of'])}',
                    style: muted),
                const SizedBox(height: 14),
                for (final t in tickets)
                  panel([
                    Row(children: [
                      Expanded(child: Text('${t['ticket_code']}', style: bold)),
                      statusPill('${t['status']}'),
                    ]),
                    Text('${t['subject'] ?? ''}', style: muted),
                  ], onTap: () => openThread(t['poe_building_ticket_id'])),
                if (units.isEmpty) const Text('No unit types with available stock.'),
                for (final u in units) unitCard(u),
              ]),
            ),
    );
  }
}