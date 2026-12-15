import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/notification_model.dart';
import '../providers/notification_provider.dart';
import '../widgets/availability_widgets.dart' show SelectRow;
import '../widgets/notification_widgets.dart';

/// "Unit changes" tab: send the pending unit/building changes of a property
/// company to contracted brokers on WhatsApp.
class UnitChangesTab extends StatelessWidget {
  const UnitChangesTab({super.key, required this.keyboardOpen});
  final bool keyboardOpen;

  Future<void> _select(
    BuildContext context,
    UnitChangesProvider p,
    int id,
  ) async {
    HapticFeedback.selectionClick();
    final error = await p.selectCompany(id);
    if (error != null && context.mounted) showNotifToast(context, error);
  }

  Future<void> _rebuild(BuildContext context, UnitChangesProvider p) async {
    final error = await p.rebuild();
    if (error != null && context.mounted) showNotifToast(context, error);
  }

  Future<void> _send(BuildContext context, UnitChangesProvider p) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final name = p.selected?.name ?? 'this property company';
    final extra = p.includeCompanyAgents
        ? '\nAgents of selected companies are included.'
        : '';
    final yes = await confirmNotifSend(
      context,
      title: 'Send on WhatsApp?',
      message: '$name\n${p.recipientSummary}$extra',
      confirmLabel: 'Send',
    );
    if (!yes || !context.mounted) return;
    final result = await p.send();
    if (!context.mounted) return;
    if (result.ok) HapticFeedback.mediumImpact();
    showNotifToast(context, result.message);
  }

  Future<void> _resume(
    BuildContext context,
    UnitChangesProvider p,
    int id,
  ) async {
    final result = await p.resume(id);
    if (!context.mounted) return;
    if (result.ok) HapticFeedback.mediumImpact();
    showNotifToast(context, result.message);
  }

  // Step 1 -------------------------------------------------------------------

  Widget _pendingCard(BuildContext context, UnitChangesProvider p) {
    final Widget body;
    if (p.pendingLoading && p.pending.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CupertinoActivityIndicator()),
      );
    } else if (p.pending.isEmpty) {
      body = const NotifEmpty(
        'No pending changes for your assigned property companies.',
        icon: CupertinoIcons.check_mark_circled,
      );
    } else {
      body = Column(
        children: [
          for (final item in p.pending)
            _PendingTile(
              item: item,
              selected: item.id == p.selectedId,
              onTap: p.busy ? null : () => _select(context, p, item.id),
            ),
        ],
      );
    }
    return NotifCard(
      title: 'Property company',
      subtitle: 'Choose a company that has unit or building changes waiting to be shared.',
      children: [body],
    );
  }

  // Step 2 -------------------------------------------------------------------

  Widget _messageCard(BuildContext context, UnitChangesProvider p) {
    const segment = EdgeInsets.symmetric(vertical: 8);
    return NotifCard(
      title: 'WhatsApp message',
      subtitle: 'Edit the text if you need to. It is sent exactly as shown.',
      children: [
        Row(
          children: [
            Expanded(
              child: SizedBox(
                width: double.infinity,
                child: CupertinoSlidingSegmentedControl<String>(
                  groupValue: p.variant,
                  backgroundColor: AppColors.background,
                  thumbColor: AppColors.card,
                  children: const {
                    'full': Padding(padding: segment, child: Text('Full')),
                    'short': Padding(padding: segment, child: Text('Short')),
                  },
                  onValueChanged: (v) {
                    if (v != null && !p.previewLoading) p.setVariant(v);
                  },
                ),
              ),
            ),
            const SizedBox(width: 4),
            IconButton(
              tooltip: 'Rebuild message and recipients',
              onPressed: p.previewLoading || p.busy
                  ? null
                  : () => _rebuild(context, p),
              icon: const Icon(CupertinoIcons.refresh),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (p.previewLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 40),
            child: Center(child: CupertinoActivityIndicator()),
          )
        else
          NotifTextField(
            key: ValueKey('msg-${p.messageEpoch}'),
            initialText: p.message,
            hint: 'Message to send',
            minLines: 8,
            maxLines: 16,
            monospace: true,
            onChanged: p.setMessage,
          ),
      ],
    );
  }

  // Step 3 -------------------------------------------------------------------

  Widget _recipientsCard(BuildContext context, UnitChangesProvider p) {
    final companies = p.companyOptions;
    final agents = p.agentOptions;
    final count = p.contactCount;
    return NotifCard(
      title: 'Recipients',
      subtitle: count > 0
          ? '$count contracted WhatsApp ${count == 1 ? 'contact' : 'contacts'} available'
          : 'No contracted contacts found. You can still add contacts by hand.',
      children: [
        PickerBox(
          child: SelectRow(
            'Broker companies',
            companies,
            p.companyIds,
            p.setCompanies,
            multi: true,
            empty: 'None',
            enabled: companies.isNotEmpty && !p.busy,
          ),
        ),
        PickerBox(
          child: SelectRow(
            'Broker agents',
            agents,
            p.agentIds,
            p.setAgents,
            multi: true,
            empty: 'None',
            enabled: agents.isNotEmpty && !p.busy,
          ),
        ),
        SwitchRow(
          title: 'Also include agents of selected companies',
          value: p.includeCompanyAgents,
          onChanged: p.setIncludeCompanyAgents,
          enabled: !p.busy,
        ),
        const Divider(height: 24, color: AppColors.border),
        ManualContactsEditor(
          contacts: p.manuals,
          onAdd: p.addManual,
          onChanged: p.updateManual,
          onRemove: p.removeManual,
        ),
      ],
    );
  }

  // History ------------------------------------------------------------------

  Widget _historyCard(BuildContext context, UnitChangesProvider p) {
    final Widget body;
    if (p.historyLoading && p.history.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CupertinoActivityIndicator()),
      );
    } else if (p.history.isEmpty) {
      body = const NotifEmpty('No sends yet');
    } else {
      body = Column(
        children: [
          for (final b in p.history)
            NotifHistoryTile(
              title: b.propertyCompany.isEmpty
                  ? 'Broadcast #${b.id}'
                  : b.propertyCompany,
              status: b.status,
              lines: [
                b.createdAt,
                '${b.changeCount} changes · ${b.recipientCount} recipients',
              ],
              onResume: b.canResume ? () => _resume(context, p, b.id) : null,
              resuming: p.activeId == b.id,
            ),
        ],
      );
    }
    return NotifCard(title: 'Send history', children: [body]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<UnitChangesProvider>();
    final pad = Responsive.pagePadding(context);
    final hasSelection = p.selectedId != null;
    return Column(
      children: [
        if (p.pendingLoading || p.previewLoading)
          const LinearProgressIndicator(minHeight: 2),
        Expanded(
          child: RefreshIndicator.adaptive(
            onRefresh: p.refresh,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: EdgeInsets.fromLTRB(pad, 8, pad, 24),
              children: [
                if (p.error != null)
                  NotifBanner(
                    p.error!,
                    tone: BannerTone.error,
                    onRetry: p.refresh,
                  ),
                _pendingCard(context, p),
                if (hasSelection) ...[
                  _messageCard(context, p),
                  _recipientsCard(context, p),
                ],
                if (p.progress.isNotEmpty) NotifBanner(p.progress),
                _historyCard(context, p),
              ],
            ),
          ),
        ),
        NotifBottomBar(
          hidden: keyboardOpen,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(
                  p.sendBlocker ?? p.recipientSummary,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: p.sendBlocker == null
                      ? const TextStyle(fontWeight: FontWeight.w700)
                      : notifMuted,
                ),
              ),
              NotifPrimaryButton(
                label: 'Send on WhatsApp',
                icon: CupertinoIcons.paperplane_fill,
                busy: p.sending,
                onPressed: p.canSend ? () => _send(context, p) : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PendingTile extends StatelessWidget {
  const _PendingTile({
    required this.item,
    required this.selected,
    required this.onTap,
  });

  final PendingChange item;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(14);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? AppColors.beige : AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? AppColors.goldDark : Colors.transparent,
            width: 1.5,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    selected
                        ? CupertinoIcons.check_mark_circled_solid
                        : CupertinoIcons.circle,
                    color: selected ? AppColors.goldDark : AppColors.muted,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name.isEmpty ? 'Company #${item.id}' : item.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(item.changesLine, style: notifMuted),
                      Text(item.reachLine, style: notifMuted),
                      if (item.lastChange.isNotEmpty)
                        Text(
                          'Last change ${formatWhen(item.lastChange)}',
                          style: notifMuted,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}