import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/core/api_constants.dart';
import 'package:property_operation_executive_app/core/app_theme.dart';
import 'package:property_operation_executive_app/core/dio_client.dart';
import 'package:property_operation_executive_app/providers/availability_provider.dart';
import 'package:property_operation_executive_app/screens/building_tickets_screen.dart';
import 'package:property_operation_executive_app/widgets/availability_widgets.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'finance_list.dart';

class FinanceScreen extends StatefulWidget {
  /// [only] opens a single page ('pending', 'published' or 'access'), used from More.
  const FinanceScreen({super.key, this.only});
  final String? only;
  @override
  State<FinanceScreen> createState() => _FinanceState();
}

class _FinanceState extends State<FinanceScreen> {
  static const _key = 'poe_finance_company';
  List<Json> companies = [];
  String companyId = '';
  late String tab = widget.only ?? 'overview';
  String? error;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final res = await context.read<DioClient>().get(ApiConstants.financeCompanies);
      final saved = (await SharedPreferences.getInstance()).getString(_key);
      companies = maps(res['data']);
      final ids = companies.map((c) => '${c['financial_company_id']}').toList();
      companyId = ids.contains(saved) ? saved! : (ids.isEmpty ? '' : ids.first);
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() => loading = false);
  }

  Future<void> choose(String id) async {
    setState(() => companyId = id);
    await (await SharedPreferences.getInstance()).setString(_key, id);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
            title: Text(const {
                  'pending': 'FC Approvals',
                  'published': 'FC Published',
                  'access': 'FC View & Hold',
                }[widget.only] ??
                'Finance')),
        body: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: loading
                ? const CupertinoActivityIndicator()
                : companyId.isEmpty
                    ? Column(mainAxisSize: MainAxisSize.min, children: [
                        Text(error ?? 'No financial companies assigned', textAlign: TextAlign.center),
                        TextButton(onPressed: load, child: const Text('Try again')),
                      ])
                    : Column(children: [
                        section('FINANCIAL COMPANY', [
                          SelectRow(
                              'Company',
                              [
                                for (final c in companies)
                                  ('${c['financial_company_id']}',
                                      '${c['fc_name'] ?? c['fc_email'] ?? c['financial_company_id']}')
                              ],
                              {companyId},
                              (v) => choose(v.first)),
                        ], footer: 'Actions apply to the selected company.'),
                        if (widget.only == null)
                          SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Row(children: [
                            for (final (id, label) in const [
                              ('overview', 'Overview'),
                              ('pending', 'Approvals'),
                              ('published', 'Published'),
                              ('access', 'View and hold'),
                            ])
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                    label: Text(label),
                                    selected: tab == id,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(() => tab = id)),
                              ),
                          ]),
                        ),
                        Expanded(
                          // A new key reloads the page when company or tab changes.
                          child: tab == 'overview'
                              ? _Overview(companyId, (t) => setState(() => tab = t),
                                  key: ValueKey(companyId))
                              : FinanceList(companyId, tab, key: ValueKey('$companyId-$tab')),
                        ),
                      ]),
          ),
        ),
      );
}

class _Overview extends StatefulWidget {
  const _Overview(this.companyId, this.open, {super.key});
  final String companyId;
  final ValueChanged<String> open;
  @override
  State<_Overview> createState() => _OverviewState();
}

class _OverviewState extends State<_Overview> {
  Json? counts;
  String? error;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final res = await context
          .read<DioClient>()
          .finance(ApiConstants.financeDashboard, widget.companyId);
      counts = Json.from((res['counts'] ?? res) as Map);
      error = null;
    } catch (e) {
      error = '$e';
    }
    if (mounted) setState(() {});
  }

  Widget stat(String label, String key, String tab, Color color) => Expanded(
        child: panel([
          Text('${counts?[key] ?? 0}',
              style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: color)),
          Text(label, style: muted),
        ], onTap: () => widget.open(tab)),
      );

  @override
  Widget build(BuildContext context) {
    const gold = AppColors.goldDark, green = AppColors.success, red = AppColors.danger;
    return RefreshIndicator.adaptive(
      onRefresh: load,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          if (error != null) Text(error!, style: const TextStyle(color: red)),
          if (counts == null && error == null) const CupertinoActivityIndicator(),
          if (counts != null) ...[
            Text('Al Jazeera publishing', style: bold),
            const SizedBox(height: 10),
            Row(children: [
              stat('Pending approvals', 'pending_fc', 'pending', gold),
              const SizedBox(width: 10),
              stat('Published', 'approved', 'published', green),
            ]),
            Row(children: [
              stat('Rejected', 'rejected', 'overview', red),
              const SizedBox(width: 10),
              stat('Unpublished', 'unpublished', 'published', gold),
            ]),
            for (final (title, prefix) in const [('View requests', 'view'), ('Hold requests', 'hold')]) ...[
              Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 10),
                  child: Text(title, style: bold)),
              Row(children: [
                stat('Pending', '${prefix}_pending', 'access', gold),
                const SizedBox(width: 8),
                stat('Approved', '${prefix}_approved', 'access', green),
                const SizedBox(width: 8),
                stat('Rejected', '${prefix}_rejected', 'access', red),
              ]),
            ],
          ],
        ],
      ),
    );
  }
}