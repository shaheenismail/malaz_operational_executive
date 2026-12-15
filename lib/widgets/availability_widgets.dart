import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/app_theme.dart';
import '../providers/availability_provider.dart';

Future<void> openPdf(String url) =>
    launchUrl(Uri.parse(url), mode: LaunchMode.inAppBrowserView);

/// iOS style grouped card.
Widget section(String title, List<Widget> children, {String? footer}) =>
    CupertinoListSection.insetGrouped(
      backgroundColor: AppColors.background,
      decoration: const BoxDecoration(color: AppColors.card),
      header: Text(title,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: AppColors.muted)),
      footer: footer == null
          ? null
          : Text(footer, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
      children: children,
    );

Widget field(String label, TextEditingController c,
        {TextInputType? type, ValueChanged<String>? onChanged}) =>
    Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
      child: Row(children: [
        SizedBox(width: 100, child: Text(label)),
        Expanded(
          child: CupertinoTextField.borderless(
              controller: c,
              keyboardType: type,
              placeholder: 'Enter',
              textAlign: TextAlign.end,
              onChanged: onChanged),
        ),
      ]),
    );

/// A row that opens a searchable sheet (single or multi select).
class SelectRow extends StatelessWidget {
  const SelectRow(this.title, this.options, this.selected, this.onDone,
      {super.key, this.multi = false, this.empty = 'All', this.enabled = true});
  final String title, empty;
  final List<Opt> options;
  final Set<String> selected;
  final ValueChanged<Set<String>> onDone;
  final bool multi, enabled;

  @override
  Widget build(BuildContext context) {
    final labels = [for (final o in options) if (selected.contains(o.$1)) o.$2];
    final value = labels.isEmpty
        ? empty
        : labels.length == 1 ? labels.first : '${labels.length} selected';
    return Opacity(
      opacity: enabled ? 1 : .4,
      child: CupertinoListTile(
        title: Text(title),
        additionalInfo: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 160),
          child: Text(value, overflow: TextOverflow.ellipsis),
        ),
        trailing: const CupertinoListTileChevron(),
        onTap: !enabled
            ? null
            : () async {
                final result = await showModalBottomSheet<Set<String>>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => _Sheet(title, options, selected, multi),
                );
                if (result != null) onDone(result);
              },
      ),
    );
  }
}

class _Sheet extends StatefulWidget {
  const _Sheet(this.title, this.options, this.selected, this.multi);
  final String title;
  final List<Opt> options;
  final Set<String> selected;
  final bool multi;
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> {
  late final picked = {...widget.selected};
  String query = '';

  @override
  Widget build(BuildContext context) {
    final list = widget.options
        .where((o) => o.$2.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: CupertinoSearchTextField(
              placeholder: widget.title, onChanged: (v) => setState(() => query = v)),
        ),
        if (widget.multi)
          Row(children: [
            TextButton(
                onPressed: () => setState(() => picked.addAll(list.map((o) => o.$1))),
                child: const Text('Select all')),
            TextButton(onPressed: () => setState(picked.clear), child: const Text('Clear')),
            const Spacer(),
            TextButton(
                onPressed: () => Navigator.pop(context, picked), child: const Text('Done')),
          ]),
        Expanded(
          child: list.isEmpty
              ? const Center(child: Text('Nothing found'))
              : ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (_, i) {
                    final (id, label) = list[i];
                    return ListTile(
                      title: Text(label),
                      trailing: picked.contains(id)
                          ? const Icon(CupertinoIcons.check_mark, color: AppColors.goldDark)
                          : null,
                      onTap: () {
                        if (!widget.multi) return Navigator.pop(context, {id});
                        setState(() => picked.contains(id) ? picked.remove(id) : picked.add(id));
                      },
                    );
                  }),
        ),
      ]),
    );
  }
}