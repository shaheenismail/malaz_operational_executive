import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_theme.dart';
import '../models/notification_model.dart';

const notifMuted = TextStyle(fontSize: 13, color: AppColors.muted);

void showNotifToast(BuildContext context, String text) =>
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));

/// Filled, rounded input style that matches the rest of the app.
InputDecoration notifInputDecoration({
  String? label,
  String? hint,
  bool multiline = false,
  Color fill = AppColors.background,
}) => InputDecoration(
  labelText: label,
  hintText: hint,
  alignLabelWithHint: multiline,
  filled: true,
  fillColor: fill,
  isDense: true,
  contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
  border: OutlineInputBorder(
    borderRadius: BorderRadius.circular(14),
    borderSide: BorderSide.none,
  ),
);

/// Rounded white card with a title, used to group every step.
class NotifCard extends StatelessWidget {
  const NotifCard({
    super.key,
    required this.title,
    required this.children,
    this.subtitle,
    this.action,
  });

  final String title;
  final String? subtitle;
  final Widget? action;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    // Material, so tiles and ripples inside paint correctly.
    child: Material(
      color: AppColors.card,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                if (action != null) action!,
              ],
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 4),
              Text(subtitle!, style: notifMuted),
            ],
            const SizedBox(height: 12),
            ...children,
          ],
        ),
      ),
    ),
  );
}

enum BannerTone { info, error }

/// Inline message: progress while sending, or a load error with retry.
class NotifBanner extends StatelessWidget {
  const NotifBanner(
    this.text, {
    super.key,
    this.tone = BannerTone.info,
    this.onRetry,
  });

  final String text;
  final BannerTone tone;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final error = tone == BannerTone.error;
    final color = error ? AppColors.danger : AppColors.goldDark;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        decoration: BoxDecoration(
          color: color.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withValues(alpha: .35)),
        ),
        child: Row(
          children: [
            Icon(
              error
                  ? CupertinoIcons.exclamationmark_circle
                  : CupertinoIcons.info_circle,
              size: 20,
              color: color,
            ),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: const TextStyle(fontSize: 14))),
            if (onRetry != null)
              TextButton(onPressed: onRetry, child: const Text('Retry')),
          ],
        ),
      ),
    );
  }
}

/// Small coloured chip for a broadcast or campaign status.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});
  final String status;

  Color get _color {
    switch (status.trim().toLowerCase()) {
      case 'completed':
      case 'complete':
      case 'sent':
      case 'done':
      case 'success':
        return AppColors.success;
      case 'failed':
      case 'error':
        return AppColors.danger;
      case 'processing':
      case 'partial':
      case 'queued':
      case 'pending':
        return AppColors.goldDark;
      default:
        return AppColors.muted;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = status.trim();
    final label = s.isEmpty ? '—' : s[0].toUpperCase() + s.substring(1);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: _color.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: _color,
        ),
      ),
    );
  }
}

/// Soft background behind a SelectRow.
class PickerBox extends StatelessWidget {
  const PickerBox({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    clipBehavior: Clip.antiAlias,
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: child,
  );
}

class SwitchRow extends StatelessWidget {
  const SwitchRow({
    super.key,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
  });

  final String title;
  final String? subtitle;
  final bool value, enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile.adaptive(
    contentPadding: EdgeInsets.zero,
    title: Text(title),
    subtitle: subtitle == null ? null : Text(subtitle!),
    value: value,
    onChanged: enabled
        ? (v) {
            HapticFeedback.selectionClick();
            onChanged(v);
          }
        : null,
  );
}

class NotifEmpty extends StatelessWidget {
  const NotifEmpty(this.text, {super.key, this.icon = CupertinoIcons.tray});
  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 18),
    child: Column(
      children: [
        Icon(icon, size: 30, color: AppColors.muted),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center, style: notifMuted),
      ],
    ),
  );
}

/// Text field that owns its controller. The parent changes [key] to reload it
/// with new [initialText] (for example when the message is rebuilt).
class NotifTextField extends StatefulWidget {
  const NotifTextField({
    super.key,
    required this.initialText,
    required this.onChanged,
    this.label,
    this.hint,
    this.minLines = 1,
    this.maxLines = 1,
    this.monospace = false,
    this.capitalization = TextCapitalization.sentences,
  });

  final String initialText;
  final ValueChanged<String> onChanged;
  final String? label, hint;
  final int minLines, maxLines;
  final bool monospace;
  final TextCapitalization capitalization;

  @override
  State<NotifTextField> createState() => _NotifTextFieldState();
}

class _NotifTextFieldState extends State<NotifTextField> {
  late final TextEditingController _controller = TextEditingController(
    text: widget.initialText,
  );

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final multiline = widget.maxLines > 1;
    return TextField(
      controller: _controller,
      minLines: widget.minLines,
      maxLines: widget.maxLines,
      textCapitalization: widget.capitalization,
      keyboardType: multiline ? TextInputType.multiline : TextInputType.text,
      textInputAction: multiline
          ? TextInputAction.newline
          : TextInputAction.next,
      style: widget.monospace
          ? const TextStyle(
              fontFamily: 'Menlo',
              fontFamilyFallback: ['Courier', 'monospace'],
              fontSize: 13,
              height: 1.4,
            )
          : null,
      decoration: notifInputDecoration(
        label: widget.label,
        hint: widget.hint,
        multiline: multiline,
      ),
      onChanged: widget.onChanged,
    );
  }
}

/// Editor for the "name + country code + WhatsApp number" list.
class ManualContactsEditor extends StatelessWidget {
  const ManualContactsEditor({
    super.key,
    required this.contacts,
    required this.onAdd,
    required this.onChanged,
    required this.onRemove,
  });

  final List<ManualContact> contacts;
  final VoidCallback onAdd;
  final ValueChanged<ManualContact> onChanged;
  final ValueChanged<String> onRemove;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Row(
        children: [
          const Expanded(
            child: Text(
              'Manual WhatsApp contacts',
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          TextButton.icon(
            onPressed: onAdd,
            icon: const Icon(CupertinoIcons.add_circled, size: 18),
            label: const Text('Add'),
          ),
        ],
      ),
      if (contacts.isEmpty)
        const Padding(
          padding: EdgeInsets.only(bottom: 4),
          child: Text(
            'Optional. Add a name, country code and WhatsApp number.',
            style: notifMuted,
          ),
        )
      else
        for (final c in contacts)
          _ManualRow(
            key: ValueKey(c.id),
            contact: c,
            onChanged: onChanged,
            onRemove: () => onRemove(c.id),
          ),
    ],
  );
}

class _ManualRow extends StatefulWidget {
  const _ManualRow({
    super.key,
    required this.contact,
    required this.onChanged,
    required this.onRemove,
  });

  final ManualContact contact;
  final ValueChanged<ManualContact> onChanged;
  final VoidCallback onRemove;

  @override
  State<_ManualRow> createState() => _ManualRowState();
}

class _ManualRowState extends State<_ManualRow> {
  late final _name = TextEditingController(text: widget.contact.name);
  late final _code = TextEditingController(text: widget.contact.countryCode);
  late final _phone = TextEditingController(text: widget.contact.phoneNo);

  @override
  void dispose() {
    _name.dispose();
    _code.dispose();
    _phone.dispose();
    super.dispose();
  }

  void _emit() => widget.onChanged(
    widget.contact.copyWith(
      name: _name.text,
      countryCode: _code.text,
      phoneNo: _phone.text,
    ),
  );

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(top: 8),
    padding: const EdgeInsets.fromLTRB(10, 10, 4, 10),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _name,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: notifInputDecoration(
                  label: 'Name (optional)',
                  fill: AppColors.card,
                ),
                onChanged: (_) => _emit(),
              ),
            ),
            IconButton(
              tooltip: 'Remove contact',
              onPressed: widget.onRemove,
              icon: const Icon(
                CupertinoIcons.minus_circle,
                color: AppColors.danger,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.only(right: 6),
          child: Row(
            children: [
              SizedBox(
                width: 92,
                child: TextField(
                  controller: _code,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9+]')),
                  ],
                  decoration: notifInputDecoration(
                    label: 'Code',
                    fill: AppColors.card,
                  ),
                  onChanged: (_) => _emit(),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: TextField(
                  controller: _phone,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.done,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: notifInputDecoration(
                    label: 'WhatsApp number',
                    fill: AppColors.card,
                  ),
                  onChanged: (_) => _emit(),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

/// One broadcast or campaign in a history list.
class NotifHistoryTile extends StatelessWidget {
  const NotifHistoryTile({
    super.key,
    required this.title,
    required this.status,
    required this.lines,
    this.onResume,
    this.resuming = false,
  });

  final String title, status;
  final List<String> lines;
  final VoidCallback? onResume;
  final bool resuming;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.only(bottom: 10),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: AppColors.background,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(width: 8),
            StatusPill(status),
          ],
        ),
        const SizedBox(height: 4),
        for (final l in lines) Text(l, style: notifMuted),
        if (onResume != null)
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: resuming ? null : onResume,
              child: resuming
                  ? const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CupertinoActivityIndicator(radius: 8),
                        SizedBox(width: 8),
                        Text('Sending…'),
                      ],
                    )
                  : const Text('Resume'),
            ),
          ),
      ],
    ),
  );
}

/// Sticky action area at the bottom of a tab. Hidden while the keyboard is up
/// so the text being edited gets the room.
class NotifBottomBar extends StatelessWidget {
  const NotifBottomBar({super.key, required this.hidden, required this.child});
  final bool hidden;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (hidden) return const SizedBox.shrink();
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 10),
          child: child,
        ),
      ),
    );
  }
}

/// Primary button with a spinner while [busy].
class NotifPrimaryButton extends StatelessWidget {
  const NotifPrimaryButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.busy = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback? onPressed;
  final bool busy;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: busy ? null : onPressed,
    style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
    child: busy
        ? const CupertinoActivityIndicator(color: Colors.white)
        : Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 18),
              const SizedBox(width: 8),
              Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
            ],
          ),
  );
}

/// iOS style confirmation before a bulk send.
Future<bool> confirmNotifSend(
  BuildContext context, {
  required String title,
  required String message,
  required String confirmLabel,
}) async {
  final yes = await showCupertinoDialog<bool>(
    context: context,
    builder: (d) => CupertinoAlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        CupertinoDialogAction(
          onPressed: () => Navigator.pop(d, false),
          child: const Text('Cancel'),
        ),
        CupertinoDialogAction(
          isDefaultAction: true,
          onPressed: () => Navigator.pop(d, true),
          child: Text(confirmLabel),
        ),
      ],
    ),
  );
  return yes == true;
}