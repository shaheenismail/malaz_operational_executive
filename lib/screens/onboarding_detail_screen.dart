import 'package:dio/dio.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/api_constants.dart';
import '../core/app_theme.dart';
import '../core/dio_client.dart';
import '../providers/availability_provider.dart' show Json, Opt, maps, opts, truthy;
import '../widgets/availability_widgets.dart';
import '../widgets/country_code_field.dart';
import 'onboarding_screen.dart' show appTypes, statusColor;

const _profile = [
  'name_en:Name (English)', 'name_ar:Name (Arabic)', 'country_code:Country code',
  'phone_no:Mobile', 'email:Email', 'preferred_lang:Language (en/ar)',
  'cr_number:CR number', 'cr_expiry:CR expiry', 'license_number:License no',
  'license_expiry:License expiry', 'agreement_expiry:Agreement expiry',
  'nationality:Nationality', 'date_of_birth:Date of birth',
  'office_address:Office address', 'office_phone:Office phone', 'website:Website',
  'specialization:Specialization', 'signatory_name:Signatory', 'signatory_qid:Signatory QID',
  'contact_name:Contact name', 'contact_phone:Contact phone', 'contact_email:Contact email',
  'manager_name:Manager name', 'manager_phone:Manager phone', 'manager_email:Manager email',
  'brokerage_company_name:Brokerage', 'brokerage_cr_number:Brokerage CR',
  'areas_covered:Areas', 'property_types:Property types', 'languages_spoken:Languages',
  'iban:IBAN', 'commission_terms:Commission terms', 'applicant_notes:Notes',
  'terms_accepted:Terms accepted', 'data_consent:Data consent',
  'agreement_signed:Agreement signed',
];
const _switches = {'terms_accepted', 'data_consent', 'agreement_signed', 'is_exclusive'};
const _lists = {
  'People': ['role:Role', 'name_en:Name', 'name_ar:Arabic name', 'qid:QID',
    'license_no:License no', 'phone:Phone', 'email:Email'],
  'Properties': ['title:Title', 'zone:Zone', 'street:Street', 'building_no:Building',
    'unit_no:Unit', 'property_type:Type', 'size_text:Size', 'bedrooms:Beds',
    'furnishing:Furnishing', 'price_or_rent:Price / rent', 'availability_date:Available',
    'tenancy_status:Tenancy', 'lease_end:Lease end'],
  'Agreements': ['counterparty_name:Counterparty', 'counterparty_name_ar:Arabic name',
    'counterparty_cr:CR', 'start_date:Start', 'expiry_date:Expiry', 'is_exclusive:Exclusive'],
};
const _tabs = ['Profile', 'People', 'Properties', 'Agreements', 'Documents', 'Activate', 'Activity'];

bool _isDate(String k) => k.endsWith('_expiry') || k.endsWith('_date') || k == 'date_of_birth' || k == 'lease_end';
String _ymd(dynamic v) => RegExp(r'^\d{4}-\d{2}-\d{2}').stringMatch('${v ?? ''}') ?? '';

class OnboardingDetailScreen extends StatefulWidget {
  const OnboardingDetailScreen(this.id, {super.key});
  final int id;
  @override
  State<OnboardingDetailScreen> createState() => _DetailState();
}

class _DetailState extends State<OnboardingDetailScreen> {
  late final DioClient api = context.read<DioClient>();
  Json data = {}, app = {}, form = {}, activation = {}, upload = {};
  Map<String, List<Json>> lists = {};
  XFile? file;
  String tab = 'Profile';
  String? error;
  bool busy = false;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final res = await api.post(ApiConstants.onboardingDetail, {'ob_application_id': widget.id});
      if (!mounted) return;
      setState(() {
        data = res;
        app = Json.from(res['application'] as Map);
        form = {
          for (final f in _profile.map((e) => e.split(':').first))
            f: _switches.contains(f)
                ? (truthy(app[f]) ? 1 : 0)
                : _isDate(f) ? _ymd(app[f]) : '${app[f] ?? ''}'
        };
        lists = {
          for (final name in _lists.keys)
            name: [
              for (final row in maps(res[name.toLowerCase()]))
                {...row, for (final k in row.keys) if (_isDate(k)) k: _ymd(row[k])}
            ]
        };
        activation = {'email': '${app['email'] ?? ''}'};
        error = null;
      });
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    }
  }

  void toast(String text) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));

  /// Posts an action, shows the server message and reloads.
  Future<Json?> run(String path, [Json body = const {}, FormData? formData]) async {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => busy = true);
    Json? res;
    try {
      res = formData != null
          ? await api.upload(path, formData)
          : await api.post(path, {'ob_application_id': widget.id, ...body});
      if (mounted) toast('${res['message'] ?? 'Done'}');
      await load();
    } catch (e) {
      if (mounted) toast('$e');
    }
    if (mounted) setState(() => busy = false);
    return res;
  }

  Future<String?> ask(String title) async {
    var text = '';
    final ok = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: Text(title),
        content: Padding(
          padding: const EdgeInsets.only(top: 12),
          child: CupertinoTextField(autofocus: true, maxLines: 3, onChanged: (v) => text = v),
        ),
        actions: [
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, false), child: const Text('Cancel')),
          CupertinoDialogAction(onPressed: () => Navigator.pop(d, true), child: const Text('Submit')),
        ],
      ),
    );
    return ok == true && text.trim().isNotEmpty ? text.trim() : null;
  }

  Future<void> status(String s, [String? prompt]) async {
    var note = '';
    if (prompt != null) {
      final text = await ask(prompt);
      if (text == null) return;
      note = text;
    }
    await run(ApiConstants.onboardingStatus, {'status': s, 'note': note});
  }

  Future<void> suspend() async {
    final reason = await ask('Reason for suspension');
    if (reason != null) await run(ApiConstants.onboardingSuspend, {'reason': reason});
  }

  Future<void> sendLink() async {
    final url = (await run(ApiConstants.onboardingSendLink))?['resume_url'];
    if (url == null || !mounted) return;
    await Clipboard.setData(ClipboardData(text: '$url'));
    if (mounted) toast('Upload link copied');
  }

  void actions() {
    final items = <(String, VoidCallback)>[
      ('Send upload link', sendLink),
      ('Mark under review', () => status('UnderReview')),
      ('Return for correction', () => status('ChangesRequested', 'What should they correct?')),
      ('Approve', () => status('Approved')),
      ('Reject', () => status('Rejected', 'Reason for rejection')),
      ('Suspend', suspend),
      if (app['status'] == 'Suspended') ('Reinstate', () => status('Activated')),
    ];
    showCupertinoModalPopup(
      context: context,
      builder: (s) => CupertinoActionSheet(
        actions: [
          for (final (label, action) in items)
            CupertinoActionSheetAction(
              isDestructiveAction: label == 'Reject' || label == 'Suspend',
              onPressed: () {
                Navigator.pop(s);
                action();
              },
              child: Text(label),
            ),
        ],
        cancelButton: CupertinoActionSheetAction(
            onPressed: () => Navigator.pop(s), child: const Text('Cancel')),
      ),
    );
  }

  /// One editable row: text, switch or date, bound to map[key].
  Widget input(Json map, String spec) {
    final [key, label] = spec.split(':');
    if (_switches.contains(key)) {
      return CupertinoListTile(
        title: Text(label),
        trailing: CupertinoSwitch(
            value: truthy(map[key]), onChanged: (v) => setState(() => map[key] = v ? 1 : 0)),
      );
    }
    if (_isDate(key)) {
      final value = _ymd(map[key]);
      return CupertinoListTile(
        title: Text(label),
        additionalInfo: Text(value.isEmpty ? 'Select' : value),
        trailing: value.isEmpty
            ? const Icon(CupertinoIcons.calendar)
            : GestureDetector(
                onTap: () => setState(() => map[key] = ''),
                child: const Icon(CupertinoIcons.clear_circled)),
        onTap: () async {
          final picked = await showDatePicker(
              context: context,
              initialDate: DateTime.tryParse(value) ?? DateTime.now(),
              firstDate: DateTime(1930),
              lastDate: DateTime(2100));
          if (picked != null && mounted) setState(() => map[key] = _ymd(picked.toIso8601String()));
        },
      );
    }
    if (key == 'country_code') {
      return Padding(
        padding: const EdgeInsets.all(12),
        child: CountryCodeField(
            // Older records may be saved without the "+".
            value: '${map[key] ?? ''}'.isEmpty ? '' : '+${'${map[key]}'.replaceAll('+', '')}',
            onChanged: (v) => setState(() => map[key] = v)),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: TextFormField(
        key: ValueKey('${identityHashCode(map)}$key'),
        initialValue: '${map[key] ?? ''}',
        obscureText: key == 'password',
        keyboardType: key.contains('phone')
            ? TextInputType.phone
            : key.contains('email') ? TextInputType.emailAddress : null,
        decoration: InputDecoration(labelText: label, border: InputBorder.none),
        onChanged: (v) => map[key] = v,
      ),
    );
  }

  Widget button(String label, VoidCallback? onTap) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
        child: FilledButton(
          onPressed: busy ? null : onTap,
          style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
          child: Text(label),
        ),
      );

  Future<void> view(Json doc) async {
    final box = context.findRenderObject() as RenderBox;
    final origin = box.localToGlobal(Offset.zero) & box.size; // needed on iPad
    try {
      final bytes = await api.bytes('${ApiConstants.onboardingFile}/${doc['ob_document_id']}');
      final name = '${doc['original_name'] ?? 'document'}';
      await SharePlus.instance.share(ShareParams(
          files: [XFile.fromData(bytes, name: name)],
          fileNameOverrides: [name],
          sharePositionOrigin: origin));
    } catch (e) {
      if (mounted) toast('$e');
    }
  }

  Future<void> send() async {
    if (file == null || upload['doc_code'] == null) return toast('Choose a document type and a file');
    final form = FormData.fromMap({
      'ob_application_id': widget.id,
      'doc_code': upload['doc_code'],
      if (_ymd(upload['expiry_date']).isNotEmpty) 'expiry_date': upload['expiry_date'],
      'file': MultipartFile.fromBytes(await file!.readAsBytes(), filename: file!.name),
    });
    final res = await run(ApiConstants.onboardingUpload, const {}, form);
    if (res != null && mounted) {
      setState(() {
        file = null;
        upload = {};
      });
    }
  }

  Future<void> review(Json doc, String s) async {
    final note = s == 'Rejected' ? await ask('Note for this document') : '';
    if (note == null) return;
    await run(ApiConstants.onboardingReview,
        {'ob_document_id': doc['ob_document_id'], 'status': s, 'admin_note': note});
  }

  Widget choose(Json map, String key, String title, List<Opt> options) => SelectRow(
      title, options, {'${map[key] ?? ''}'}, (v) => setState(() => map[key] = v.first),
      empty: 'Choose');

  List<Widget> documents() {
    final types = opts(data['doc_types'], 'doc_code', 'doc_name');
    final names = {for (final t in types) t.$1: t.$2};
    return [
      section('UPLOAD', [
        choose(upload, 'doc_code', 'Document type', types),
        input(upload, 'expiry_date:Expiry date'),
        CupertinoListTile(
          title: Text(file?.name ?? 'Choose file'),
          trailing: const Icon(CupertinoIcons.paperclip),
          onTap: () async {
            final picked = await openFile(acceptedTypeGroups: const [
              XTypeGroup(
                  label: 'Documents',
                  extensions: ['pdf', 'jpg', 'jpeg', 'png'],
                  uniformTypeIdentifiers: ['com.adobe.pdf', 'public.image'])
            ]);
            if (picked != null && mounted) setState(() => file = picked);
          },
        ),
      ]),
      button('Upload document', send),
      for (final d in maps(data['documents']))
        section(names['${d['doc_code']}'] ?? '${d['doc_code']}', [
          CupertinoListTile(
            title: Text('${d['original_name'] ?? 'File'}'),
            subtitle: Text('${d['status'] ?? ''}  ${_ymd(d['expiry_date'])}  ${d['admin_note'] ?? ''}'),
            trailing: const Icon(CupertinoIcons.eye),
            onTap: () => view(d),
          ),
          Row(mainAxisAlignment: MainAxisAlignment.end, children: [
            TextButton(
                onPressed: busy ? null : () => review(d, 'Rejected'),
                child: const Text('Reject', style: TextStyle(color: AppColors.danger))),
            TextButton(
                onPressed: busy ? null : () => review(d, 'Approved'), child: const Text('Approve')),
          ]),
        ]),
    ];
  }

  Future<void> activate() async {
    final type = app['app_type'];
    final res = await run(ApiConstants.onboardingActivate, {
      'email': activation['email'],
      'password': activation['password'] ?? '',
      if (type == 'brokerage_company' && activation['broker_company_template_id'] != null)
        'broker_company_template_id': int.parse('${activation['broker_company_template_id']}'),
      if (type == 'individual_broker' && activation['broker_company_id'] != null)
        'broker_company_id': int.parse('${activation['broker_company_id']}'),
      if (type == 'property_owner' && '${activation['commission_percentage'] ?? ''}'.isNotEmpty)
        'commission_percentage': activation['commission_percentage'],
    });
    if (res?['login_email'] == null || !mounted) return;
    final login = '${res!['login_email']} / ${res['login_password'] ?? ''}';
    await showCupertinoDialog(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: const Text('Login created'),
        content: Text(login),
        actions: [
          CupertinoDialogAction(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: login));
                Navigator.pop(d);
              },
              child: const Text('Copy')),
        ],
      ),
    );
  }

  List<Widget> body() {
    final type = app['app_type'];
    if (tab == 'Profile') {
      return [
        section('PROFILE', [for (final f in _profile) input(form, f)]),
        button('Save profile', () {
          final out = {...form};
          for (final k in ['phone_no', 'office_phone', 'contact_phone', 'manager_phone']) {
            out[k] = '${out[k]}'.replaceAll(RegExp(r'\D'), '');
          }
          final code = '${out['country_code']}'.replaceAll(RegExp(r'\D'), '');
          out['country_code'] = code.isEmpty ? '' : '+$code';
          run(ApiConstants.onboardingUpdate, out);
        }),
      ];
    }
    if (_lists.containsKey(tab)) {
      final rows = lists[tab]!;
      return [
        for (final row in rows)
          section('${rows.indexOf(row) + 1}', [
            for (final f in _lists[tab]!) input(row, f),
            TextButton(
                onPressed: () => setState(() => rows.remove(row)),
                child: const Text('Remove', style: TextStyle(color: AppColors.danger))),
          ]),
        TextButton(
            onPressed: () => setState(
                () => rows.add(tab == 'People' ? {'role': 'broker'} : <String, dynamic>{})),
            child: const Text('Add new')),
        button('Save ${tab.toLowerCase()}',
            () => run('${ApiConstants.onboarding}/${tab.toLowerCase()}', {tab.toLowerCase(): rows})),
      ];
    }
    if (tab == 'Documents') return documents();
    if (tab == 'Activate') {
      return [
        section('LOGIN', [
          input(activation, 'email:Login email'),
          if (type != 'property_owner') input(activation, 'password:Password'),
          if (type == 'brokerage_company')
            choose(activation, 'broker_company_template_id', 'Template',
                opts(data['templates'], 'broker_company_template_id', 'template_name')),
          if (type == 'individual_broker')
            choose(activation, 'broker_company_id', 'Brokerage company', [
              for (final c in maps(data['broker_companies']))
                ('${c['broker_company_id']}', '${c['company_name'] ?? c['user_name']}')
            ]),
          if (type == 'property_owner') input(activation, 'commission_percentage:Commission %'),
        ], footer: 'Only approved applications can be activated.'),
        button('Activate', app['status'] == 'Approved' ? activate : null),
      ];
    }
    return [
      for (final a in maps(data['activity']))
        section('${a['created_at'] ?? ''}', [
          CupertinoListTile(
              title: Text('${a['action'] ?? ''}'),
              subtitle: Text('${a['message'] ?? a['actor_type'] ?? ''}', maxLines: 5)),
        ]),
    ];
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: Text('${app['ref_no'] ?? 'Application'}'),
          actions: [
            if (app.isNotEmpty)
              IconButton(
                  onPressed: busy ? null : actions,
                  icon: const Icon(CupertinoIcons.ellipsis_circle)),
          ],
          bottom: busy ? const PreferredSize(preferredSize: Size.fromHeight(2), child: LinearProgressIndicator(minHeight: 2)) : null,
        ),
        body: app.isEmpty
            ? Center(child: error == null ? const CupertinoActivityIndicator() : Text(error!))
            : SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 700),
                    child: SingleChildScrollView(
                      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                        section(appTypes[app['app_type']] ?? '', [
                          CupertinoListTile(
                            title: Text('${app['name_en'] ?? app['name_ar'] ?? '—'}'),
                            subtitle: Text('${app['country_code'] ?? ''} ${app['phone_no'] ?? ''}'),
                            additionalInfo: Text('${app['status']}',
                                style: TextStyle(color: statusColor('${app['status']}'))),
                          ),
                        ], footer: app['suspend_reason'] ?? app['reject_reason'] ?? app['changes_note']),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Row(children: [
                            for (final t in _tabs)
                              Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                    label: Text(t),
                                    selected: tab == t,
                                    showCheckmark: false,
                                    onSelected: (_) => setState(() => tab = t)),
                              ),
                          ]),
                        ),
                        ...body(),
                        const SizedBox(height: 24),
                      ]),
                    ),
                  ),
                ),
              ),
      );
}