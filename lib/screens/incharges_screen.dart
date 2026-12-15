import 'package:enefty_icons/enefty_icons.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../providers/building_provider.dart';
import '../services/building_service.dart';
import '../widgets/picker.dart';

class InchargesScreen extends StatelessWidget {
  const InchargesScreen(
      {super.key, required this.building, required this.onCount});
  final Building building;
  final ValueChanged<int> onCount;

  Future<void> _delete(
      BuildContext context, InchargeProvider p, Incharge c) async {
    final yes = await showCupertinoDialog<bool>(
      context: context,
      builder: (d) => CupertinoAlertDialog(
        title: Text('Delete ${c.name}?'),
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
    if (yes != true) return;
    final ok = await p.delete(c.id);
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(p.error ?? 'Delete failed')));
    }
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) =>
            InchargeProvider(c.read(), building.id, onCount)..load(),
        child: Consumer<InchargeProvider>(
          builder: (context, p, _) => Scaffold(
            appBar: AppBar(title: Text(building.name)),
            floatingActionButton: FloatingActionButton.extended(
              icon: const Icon(EneftyIcons.user_add_outline),
              label: const Text('Add incharge'),
              onPressed: () async {
                final added = await showModalBottomSheet<bool>(
                  context: context,
                  isScrollControlled: true,
                  useSafeArea: true,
                  showDragHandle: true,
                  builder: (_) => _AddForm(p.service, building.id),
                );
                if (added == true) await p.load();
              },
            ),
            body: p.loading
                ? const Center(child: CupertinoActivityIndicator(radius: 14))
                : p.error != null && p.items.isEmpty
                    ? Center(
                        child: TextButton(
                            onPressed: p.load,
                            child: Text('${p.error}\nTap to retry',
                                textAlign: TextAlign.center)))
                    : p.items.isEmpty
                        ? const Center(child: Text('No incharges yet.'))
                        : ListView(
                            padding:
                                const EdgeInsets.fromLTRB(12, 12, 12, 90),
                            children: [
                              for (final c in p.items)
                                Card(
                                  color: AppColors.card,
                                  child: ListTile(
                                    title: Text('${c.name} (${c.role})'),
                                    subtitle: Text(
                                        '${c.phone}\n${c.comment}'.trim()),
                                    trailing: IconButton(
                                      tooltip: 'Delete',
                                      icon: const Icon(
                                          EneftyIcons.trash_outline,
                                          color: AppColors.danger),
                                      onPressed: () => _delete(context, p, c),
                                    ),
                                  ),
                                ),
                            ],
                          ),
          ),
        ),
      );
}

class _AddForm extends StatefulWidget {
  const _AddForm(this.service, this.buildingId);
  final BuildingService service;
  final int buildingId;

  @override
  State<_AddForm> createState() => _AddFormState();
}

class _AddFormState extends State<_AddForm> {
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _comment = TextEditingController();
  Option? _role;
  String _code = '+974';
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _comment.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
    } catch (e) {
      _error = '$e';
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _pickRole() => _run(() async {
        final roles = await widget.service.contactRoles();
        if (!mounted) return;
        _role = await showPicker(context, 'role', roles) ?? _role;
      });

  Future<void> _pickCode() => _run(() async {
        final codes = await widget.service.countryCodes();
        if (!mounted) return;
        final picked = await showPicker(context, 'country', codes);
        if (picked != null) _code = '${picked.value}';
      });

  Future<void> _save() => _run(() async {
        if (_role == null ||
            _name.text.trim().isEmpty ||
            _phone.text.length < 6) {
          _error = 'Choose a role and enter a name and phone number.';
          return;
        }
        final comment = _comment.text.trim();
        await widget.service.saveIncharge({
          'v2_building_id': widget.buildingId,
          'v2_contact_detail_id': _role!.value,
          'contact_name': _name.text.trim(),
          'country_code': _code,
          'phone_no': _phone.text,
          'comment': comment.isEmpty ? null : comment,
        });
        if (mounted) Navigator.pop(context, true);
      });

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
            20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            OutlinedButton(
                onPressed: _pickRole,
                child: Text(_role?.label ?? 'Choose role')),
            TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(labelText: 'Name')),
            TextField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: InputDecoration(
                labelText: 'Phone',
                prefixIcon:
                    TextButton(onPressed: _pickCode, child: Text(_code)),
              ),
            ),
            TextField(
                controller: _comment,
                decoration:
                    const InputDecoration(labelText: 'Comment (optional)')),
            if (_error != null)
              Text(_error!,
                  style: const TextStyle(color: AppColors.danger)),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: _busy ? null : _save,
              child: _busy
                  ? const CupertinoActivityIndicator()
                  : const Text('Save incharge'),
            ),
          ],
        ),
      );
}