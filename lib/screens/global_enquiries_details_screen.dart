import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/global_constants.dart';
import 'package:property_operation_executive_app/screens/global_utils.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/global_enquiry_model.dart';
import '../providers/global_enquiry_provider.dart';
import '../services/global_service.dart';
import '../widgets/global_widgets.dart';
import 'global_listing_details_screen.dart';

class GlobalEnquiryDetailsScreen extends StatelessWidget {
  const GlobalEnquiryDetailsScreen({super.key, required this.id});
  final int id;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => GlobalEnquiryDetailProvider(c.read<GlobalService>(), id)
          ..load(),
        child: _Body(id: id),
      );
}

class _Body extends StatefulWidget {
  const _Body({required this.id});
  final int id;

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  int _tab = 0; // 0 overview, 1 notes, 2 contacts, 3 chat
  final _publicNote = TextEditingController();
  final _companyNote = TextEditingController();
  final _chat = TextEditingController();
  final _chatScroll = ScrollController();

  @override
  void dispose() {
    _publicNote.dispose();
    _companyNote.dispose();
    _chat.dispose();
    _chatScroll.dispose();
    super.dispose();
  }

  void _toast(String message) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));

  /// Runs [call]; shows the error or [success] and returns whether it worked.
  Future<bool> _do(Future<String?> call, {String? success}) async {
    final error = await call;
    if (!mounted) return false;
    if (error != null) {
      _toast(error);
      return false;
    }
    if (success != null) _toast(success);
    return true;
  }

  Future<bool> _confirm(String title, String message) async {
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          CupertinoDialogAction(
              onPressed: () => Navigator.pop(d, false),
              child: const Text('Cancel')),
          CupertinoDialogAction(
              isDestructiveAction: true,
              onPressed: () => Navigator.pop(d, true),
              child: const Text('Delete')),
        ],
      ),
    );
    return yes == true;
  }

  void _scrollChatToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_chatScroll.hasClients) {
        _chatScroll.animateTo(_chatScroll.position.maxScrollExtent,
            duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      }
    });
  }

  // ---------------------------------------------------------------- overview

  Widget _listingCard(GlobalEnquiryDetailProvider data, EnquiryDetail d) {
    final l = d.listing;
    final saving = data.busy == 'save';
    return Card(
      color: AppColors.card,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (l != null && l.coverUrl.isNotEmpty)
          AspectRatio(aspectRatio: 16 / 8, child: GlobalImage(l.coverUrl)),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(l?.title ?? 'Listing',
                style:
                    const TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            if (l != null) ...[
              const SizedBox(height: 4),
              Text(
                  [l.address, l.country].whereType<String>().join(' · '),
                  style: const TextStyle(color: AppColors.muted)),
              const SizedBox(height: 6),
              Text(l.priceLabel,
                  style: const TextStyle(
                      color: AppColors.goldDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
              const SizedBox(height: 4),
              Text(
                  'Source: ${l.source ?? '—'}'
                  '${d.listingSavedAt == null ? '' : ' · Saved ${formatStamp(d.listingSavedAt)}'}',
                  style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
            ],
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              if (l != null && l.id.isNotEmpty)
                OutlinedButton.icon(
                  onPressed: () => Navigator.push(
                      context,
                      CupertinoPageRoute(
                          builder: (_) => GlobalListingDetailsScreen(
                              id: l.id, initial: l))),
                  icon: const Icon(CupertinoIcons.eye, size: 18),
                  label: const Text('Live listing'),
                ),
              if (l?.url != null)
                OutlinedButton.icon(
                  onPressed: () => openUrl(l!.url!),
                  icon: const Icon(CupertinoIcons.arrow_up_right_square,
                      size: 18),
                  label: const Text('Source URL'),
                ),
              FilledButton.icon(
                onPressed: saving
                    ? null
                    : () => _do(data.saveListing(),
                        success: 'Listing details saved.'),
                icon: saving
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CupertinoActivityIndicator(color: Colors.white))
                    : const Icon(CupertinoIcons.floppy_disk, size: 18),
                label: const Text('Save details'),
              ),
            ]),
          ]),
        ),
      ]),
    );
  }

  Widget _statusCard(GlobalEnquiryDetailProvider data, EnquiryDetail d) {
    final locked = data.busy == 'status';
    final current =
        const ['pending', 'open', 'closed'].contains(d.status) ? d.status : null;
    return SectionCard(
      title: 'Status',
      subtitle: d.createdAt == null ? null : 'Created ${formatStamp(d.createdAt)}',
      trailing: locked
          ? const CupertinoActivityIndicator()
          : EnquiryStatusPill(d.status),
      child: SizedBox(
        width: double.infinity,
        child: CupertinoSlidingSegmentedControl<String>(
          groupValue: current,
          children: {
            for (final s in const ['pending', 'open', 'closed'])
              s: Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(titleCase(s),
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
          },
          onValueChanged: (v) {
            if (v == null || v == d.status || locked) return;
            _do(data.setStatus(v), success: 'Status set to ${titleCase(v)}.');
          },
        ),
      ),
    );
  }

  Widget _enquirerCard(EnquiryDetail d) => SectionCard(
        title: 'Enquirer',
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          LabelValue('Name', d.name),
          LabelValue('Type', d.enquirerLabel),
          LabelValue('Company', d.company),
          LabelValue('Email', d.email,
              onTap: d.email == null ? null : () => sendEmail(d.email!)),
          LabelValue('Phone', d.phone,
              onTap: d.phone == null ? null : () => callPhone(d.phone!)),
          LabelValue('Message', d.message),
          if (d.phone != null || d.email != null) ...[
            const SizedBox(height: 8),
            Row(children: [
              if (d.phone != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => callPhone(d.phone!),
                    icon: const Icon(CupertinoIcons.phone, size: 18),
                    label: const Text('Call'),
                  ),
                ),
              if (d.phone != null && d.email != null) const SizedBox(width: 10),
              if (d.email != null)
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => sendEmail(d.email!),
                    icon: const Icon(CupertinoIcons.mail, size: 18),
                    label: const Text('Email'),
                  ),
                ),
            ]),
          ],
        ]),
      );

  // ------------------------------------------------------------------- notes

  Widget _noteSection(
    GlobalEnquiryDetailProvider data,
    EnquiryDetail d, {
    required String visibility,
    required String title,
    required String badge,
    required Color badgeColor,
    required String hint,
    required TextEditingController controller,
    required String empty,
  }) {
    final notes = d.notes.where((n) => n.visibility == visibility).toList();
    final adding = data.busy == 'note-$visibility';
    return SectionCard(
      title: title,
      trailing: Pill(badge, color: badgeColor),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (notes.isEmpty)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(empty,
                style: const TextStyle(color: AppColors.muted, fontSize: 13)),
          ),
        for (final n in notes)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.fromLTRB(12, 8, 4, 10),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Expanded(
                  child: Text(
                      '${n.author ?? 'Executive'}'
                      '${n.createdAt == null ? '' : ' · ${formatStamp(n.createdAt)}'}',
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 12)),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: data.busy != null
                      ? null
                      : () async {
                          if (await _confirm('Delete note?',
                              'This note will be removed.')) {
                            await _do(data.deleteNote(n.id));
                          }
                        },
                  icon: const Icon(CupertinoIcons.trash,
                      size: 18, color: AppColors.danger),
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(n.text),
              ),
            ]),
          ),
        TextField(
          controller: controller,
          minLines: 2,
          maxLines: 5,
          textCapitalization: TextCapitalization.sentences,
          decoration: _field(hint),
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton(
            onPressed: adding
                ? null
                : () async {
                    final text = controller.text.trim();
                    if (text.isEmpty) return;
                    if (await _do(data.addNote(visibility, text),
                        success: 'Note added.')) {
                      controller.clear();
                    }
                  },
            child: adding
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CupertinoActivityIndicator(color: Colors.white))
                : Text(visibility == GlobalConstants.notePublic
                    ? 'Add public note'
                    : 'Add company note'),
          ),
        ),
      ]),
    );
  }

  InputDecoration _field(String hint) => InputDecoration(
        hintText: hint,
        filled: true,
        fillColor: AppColors.background,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  // ---------------------------------------------------------------- contacts

  Future<void> _addContact(GlobalEnquiryDetailProvider data) async {
    final result = await showModalBottomSheet<_ContactDraft>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: AppColors.card,
      builder: (_) => const _ContactSheet(),
    );
    if (result == null) return;
    await _do(
      data.saveContact(
          name: result.name,
          date: result.date,
          phone: result.phone,
          notes: result.notes),
      success: 'Contact saved.',
    );
  }

  Widget _contacts(GlobalEnquiryDetailProvider data, EnquiryDetail d) =>
      SectionCard(
        title: 'Unit contacts',
        subtitle: 'People you contacted about this unit',
        trailing: data.busy == 'contact'
            ? const CupertinoActivityIndicator()
            : null,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (d.contacts.isEmpty)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text('No contacts logged.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
            ),
          for (final c in d.contacts)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.fromLTRB(12, 10, 4, 10),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppColors.border),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(c.name ?? 'Contact',
                            style: const TextStyle(fontWeight: FontWeight.w800)),
                        if (c.phone != null)
                          InkWell(
                            onTap: () => callPhone(c.phone!),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 3),
                              child: Text(c.phone!,
                                  style: const TextStyle(
                                      color: AppColors.goldDark,
                                      fontWeight: FontWeight.w600)),
                            ),
                          ),
                        Text(c.date == null ? 'No date' : formatStamp(c.date),
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                        if (c.notes != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(c.notes!),
                          ),
                      ]),
                ),
                IconButton(
                  visualDensity: VisualDensity.compact,
                  onPressed: data.busy != null
                      ? null
                      : () async {
                          if (await _confirm('Delete contact?',
                              'This contact log will be removed.')) {
                            await _do(data.deleteContact(c.id));
                          }
                        },
                  icon: const Icon(CupertinoIcons.trash,
                      size: 18, color: AppColors.danger),
                ),
              ]),
            ),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: data.busy != null ? null : () => _addContact(data),
              icon: const Icon(CupertinoIcons.person_badge_plus, size: 18),
              label: const Text('Log a contact'),
            ),
          ),
        ]),
      );

  // -------------------------------------------------------------------- chat

  Widget _bubble(EnquiryChatMessage m) {
    final mine = m.senderType == GlobalConstants.chatSelf;
    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(
            maxWidth: MediaQuery.sizeOf(context).width * 0.78),
        child: Column(
            crossAxisAlignment:
                mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(6, 8, 6, 3),
                child: Text(
                    '${m.senderName ?? humanize(m.senderType)}'
                    '${m.createdAt == null ? '' : ' · ${formatStamp(m.createdAt)}'}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 11.5)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: mine ? AppColors.goldLight.withValues(alpha: 0.45) : AppColors.card,
                  borderRadius: BorderRadius.only(
                    topLeft: const Radius.circular(18),
                    topRight: const Radius.circular(18),
                    bottomLeft: Radius.circular(mine ? 18 : 4),
                    bottomRight: Radius.circular(mine ? 4 : 18),
                  ),
                  border: Border.all(color: AppColors.border),
                ),
                child: Text(m.message, style: const TextStyle(height: 1.3)),
              ),
            ]),
      ),
    );
  }

  Widget _chatTab(GlobalEnquiryDetailProvider data, EnquiryDetail d) {
    final sending = data.busy == 'chat';
    return Column(children: [
      Expanded(
        child: d.chat.isEmpty
            ? const GlobalEmpty('No messages yet.\nStart the conversation below.',
                icon: CupertinoIcons.chat_bubble_2)
            : ListView.builder(
                controller: _chatScroll,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                itemCount: d.chat.length,
                itemBuilder: (_, i) => _bubble(d.chat[i]),
              ),
      ),
      Container(
        decoration: const BoxDecoration(
          color: AppColors.card,
          border: Border(top: BorderSide(color: AppColors.border)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
            child: Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Expanded(
                child: TextField(
                  controller: _chat,
                  minLines: 1,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: _field('Write a message…').copyWith(
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(22),
                      borderSide: const BorderSide(color: AppColors.border),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton.filled(
                onPressed: sending
                    ? null
                    : () async {
                        final text = _chat.text.trim();
                        if (text.isEmpty) return;
                        if (await _do(data.sendChat(text))) {
                          _chat.clear();
                          _scrollChatToEnd();
                        }
                      },
                icon: sending
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CupertinoActivityIndicator(color: Colors.white))
                    : const Icon(CupertinoIcons.arrow_up),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  // ------------------------------------------------------------------ build

  Widget _scrollable(GlobalEnquiryDetailProvider data, List<Widget> children) =>
      RefreshIndicator.adaptive(
        color: AppColors.goldDark,
        onRefresh: () => data.load(silent: true),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          children: [
            for (final c in children) ...[c, const SizedBox(height: 12)],
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final data = context.watch<GlobalEnquiryDetailProvider>();
    final d = data.detail;

    if (d == null) {
      return Scaffold(
        appBar: AppBar(title: Text('Enquiry #${widget.id}')),
        body: data.loading
            ? const Center(child: CupertinoActivityIndicator())
            : Center(
                child: GlobalErrorBox(data.error ?? 'Enquiry not found',
                    onRetry: data.load)),
      );
    }

    final Widget content = switch (_tab) {
      1 => _scrollable(data, [
          _noteSection(data, d,
              visibility: GlobalConstants.notePublic,
              title: 'Public notes',
              badge: 'Visible to enquirer',
              badgeColor: AppColors.goldDark,
              hint: 'Share an update the enquirer can see…',
              controller: _publicNote,
              empty: 'No public notes yet.'),
          _noteSection(data, d,
              visibility: GlobalConstants.noteCompany,
              title: 'Company info',
              badge: 'Internal only',
              badgeColor: AppColors.muted,
              hint: 'Internal notes for the team…',
              controller: _companyNote,
              empty: 'No company notes yet.'),
        ]),
      2 => _scrollable(data, [_contacts(data, d)]),
      3 => _chatTab(data, d),
      _ => _scrollable(data, [
          _listingCard(data, d),
          _statusCard(data, d),
          _enquirerCard(d),
        ]),
    };

    return Scaffold(
      appBar: AppBar(
        title: Text('Enquiry #${d.id}'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: data.loading ? null : () => data.load(silent: true),
            icon: const Icon(CupertinoIcons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<int>(
                  groupValue: _tab,
                  padding: const EdgeInsets.all(3),
                  children: {
                    0: _segment('Overview'),
                    1: _segment('Notes ${d.notes.length}'),
                    2: _segment('Contacts ${d.contacts.length}'),
                    3: _segment('Chat ${d.chat.length}'),
                  },
                  onValueChanged: (v) {
                    if (v == null) return;
                    setState(() => _tab = v);
                    if (v == 3) _scrollChatToEnd();
                  },
                ),
              ),
            ),
            if (data.error != null) GlobalErrorBox(data.error!),
            Expanded(child: content),
          ]),
        ),
      ),
    );
  }

  Widget _segment(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
        child: Text(text,
            maxLines: 1,
            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
      );
}

class _ContactDraft {
  const _ContactDraft(this.name, this.date, this.phone, this.notes);
  final String name, date, phone, notes;
}

/// Bottom sheet form for "Log a contact".
class _ContactSheet extends StatefulWidget {
  const _ContactSheet();

  @override
  State<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<_ContactSheet> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();
  final _dateText = TextEditingController();
  DateTime? _date;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _notes.dispose();
    _dateText.dispose();
    super.dispose();
  }

  String _iso(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  Future<void> _pickDate() async {
    var temp = _date ?? DateTime.now();
    await showCupertinoModalPopup<void>(
      context: context,
      builder: (popup) => Container(
        height: 300,
        color: AppColors.card,
        child: SafeArea(
          top: false,
          child: Column(children: [
            Row(mainAxisAlignment: MainAxisAlignment.end, children: [
              CupertinoButton(
                onPressed: () {
                  setState(() {
                    _date = temp;
                    _dateText.text = formatStamp(_iso(temp));
                  });
                  Navigator.pop(popup);
                },
                child: const Text('Done'),
              ),
            ]),
            Expanded(
              child: CupertinoDatePicker(
                mode: CupertinoDatePickerMode.date,
                initialDateTime: temp,
                maximumDate: DateTime.now().add(const Duration(days: 1)),
                onDateTimeChanged: (v) => temp = v,
              ),
            ),
          ]),
        ),
      ),
    );
  }

  InputDecoration _dec(String hint, {Widget? suffix}) => InputDecoration(
        hintText: hint,
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.background,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: AppColors.border),
        ),
      );

  void _save() {
    if (_name.text.trim().isEmpty && _phone.text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
            const SnackBar(content: Text('Enter a contact name or phone.')));
      return;
    }
    Navigator.pop(
        context,
        _ContactDraft(_name.text, _date == null ? '' : _iso(_date!),
            _phone.text, _notes.text));
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('Log a contact',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
                const SizedBox(height: 14),
                TextField(
                    controller: _name,
                    textCapitalization: TextCapitalization.words,
                    decoration: _dec('Contact person name')),
                const SizedBox(height: 10),
                GestureDetector(
                  onTap: _pickDate,
                  child: AbsorbPointer(
                    child: TextField(
                      controller: _dateText,
                      decoration: _dec('Contacted date',
                          suffix: const Icon(CupertinoIcons.calendar)),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                    controller: _phone,
                    keyboardType: TextInputType.phone,
                    decoration: _dec('Contacted phone')),
                const SizedBox(height: 10),
                TextField(
                    controller: _notes,
                    minLines: 2,
                    maxLines: 4,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: _dec('Special notes')),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14))),
                    onPressed: _save,
                    child: const Text('Save contact',
                        style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
                ),
              ]),
        ),
      );
}