import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../core/app_theme.dart';
import '../models/notification_model.dart';
import '../providers/notification_provider.dart';
import '../widgets/availability_widgets.dart' show SelectRow;
import '../widgets/notification_widgets.dart';

/// "Custom" tab: write your own message and send it to broker companies and
/// agents over WhatsApp, push (FCM) and/or email.
class CustomNotificationTab extends StatelessWidget {
  const CustomNotificationTab({super.key, required this.keyboardOpen});
  final bool keyboardOpen;

  static const _channelIcons = {
    NotifChannel.whatsapp: CupertinoIcons.chat_bubble_text,
    NotifChannel.fcm: CupertinoIcons.bell,
    NotifChannel.email: CupertinoIcons.mail,
  };

  Future<void> _preview(
    BuildContext context,
    CustomNotificationProvider p,
  ) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final error = await p.runPreview();
    if (error != null && context.mounted) showNotifToast(context, error);
  }

  Future<void> _send(BuildContext context, CustomNotificationProvider p) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final yes = await confirmNotifSend(
      context,
      title: 'Send notification?',
      message:
          '"${p.title.trim()}"\n${p.recipientSummary}\nvia ${p.channelSummary}',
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
    CustomNotificationProvider p,
    int id,
  ) async {
    final result = await p.resume(id);
    if (!context.mounted) return;
    if (result.ok) HapticFeedback.mediumImpact();
    showNotifToast(context, result.message);
  }

  Widget _audienceCard(CustomNotificationProvider p) => NotifCard(
    title: 'Audience',
    children: [
      SwitchRow(
        title: 'Broker companies',
        value: p.audienceCompanies,
        onChanged: p.setAudienceCompanies,
        enabled: !p.busy,
      ),
      SwitchRow(
        title: 'Broker agents',
        value: p.audienceAgents,
        onChanged: p.setAudienceAgents,
        enabled: !p.busy,
      ),
      SwitchRow(
        title: 'Include agents of selected companies',
        value: p.includeCompanyAgents,
        onChanged: p.setIncludeCompanyAgents,
        enabled: p.audienceAgents && !p.busy,
      ),
    ],
  );

  Widget _channelsCard(CustomNotificationProvider p) => NotifCard(
    title: 'Channels',
    subtitle: 'Push is only delivered to agents who have the app.',
    children: [
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [for (final c in NotifChannel.values) _channelChip(p, c)],
      ),
    ],
  );

  Widget _channelChip(CustomNotificationProvider p, NotifChannel c) {
    final selected = p.channels.contains(c);
    final fg = selected ? Colors.white : AppColors.ink;
    return FilterChip(
      avatar: Icon(_channelIcons[c], size: 16, color: fg),
      label: Text(c.label),
      selected: selected,
      showCheckmark: false,
      backgroundColor: AppColors.background,
      selectedColor: AppColors.ink,
      labelStyle: TextStyle(color: fg, fontWeight: FontWeight.w600),
      side: BorderSide.none,
      shape: const StadiumBorder(),
      onSelected: p.busy
          ? null
          : (_) {
              HapticFeedback.selectionClick();
              p.toggleChannel(c);
            },
    );
  }

  Widget _recipientsCard(CustomNotificationProvider p) {
    final companies = p.meta.companyOptions;
    final agents = p.meta.agentOptions;
    return NotifCard(
      title: 'Recipients',
      subtitle: p.metaLoading && companies.isEmpty
          ? 'Loading contracted brokers…'
          : '${companies.length} contracted companies · ${agents.length} agents'
                ' (${p.meta.agentsWithPush} with the app)',
      children: [
        PickerBox(
          child: SelectRow(
            'Broker companies',
            companies,
            p.companyIds,
            p.setCompanies,
            multi: true,
            empty: 'None',
            enabled: p.audienceCompanies && companies.isNotEmpty && !p.busy,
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
            enabled: p.audienceAgents && agents.isNotEmpty && !p.busy,
          ),
        ),
        const Divider(height: 24, color: AppColors.border),
        ManualContactsEditor(
          contacts: p.manuals,
          onAdd: p.addManual,
          onChanged: p.updateManual,
          onRemove: p.removeManual,
        ),
        if (p.meta.propertyCompanies.isEmpty && !p.metaLoading)
          const Padding(
            padding: EdgeInsets.only(top: 10),
            child: Text(
              'No assigned property companies on this login.',
              style: notifMuted,
            ),
          ),
      ],
    );
  }

  Widget _messageCard(CustomNotificationProvider p) => NotifCard(
    title: 'Message',
    subtitle: 'Use {name} and {company} to personalise it.',
    children: [
      NotifTextField(
        initialText: p.title,
        label: 'Title',
        capitalization: TextCapitalization.sentences,
        onChanged: p.setTitle,
      ),
      const SizedBox(height: 10),
      NotifTextField(
        initialText: p.message,
        label: 'Message',
        minLines: 5,
        maxLines: 12,
        onChanged: p.setMessage,
      ),
    ],
  );

  Widget _reachCard(CustomPreview r) => NotifCard(
    title: 'Reach preview',
    children: [
      Text(
        '${r.recipientCount} ${r.recipientCount == 1 ? 'recipient' : 'recipients'}',
        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 2),
      Text(
        '${r.companies} companies · ${r.agents} agents · ${r.manual} manual',
        style: notifMuted,
      ),
      if (r.channels.isNotEmpty) const SizedBox(height: 10),
      for (final e in r.channels.entries)
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 3),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  NotifChannel.labelFor(e.key),
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
              Text(
                '${e.value.reachable} ready · ${e.value.skipped} skipped',
                style: notifMuted,
              ),
            ],
          ),
        ),
    ],
  );

  Widget _historyCard(BuildContext context, CustomNotificationProvider p) {
    final Widget body;
    if (p.campaignsLoading && p.campaigns.isEmpty) {
      body = const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(child: CupertinoActivityIndicator()),
      );
    } else if (p.campaigns.isEmpty) {
      body = const NotifEmpty('No campaigns yet');
    } else {
      body = Column(
        children: [
          for (final c in p.campaigns)
            NotifHistoryTile(
              title: c.title.isEmpty ? 'Campaign #${c.id}' : c.title,
              status: c.status,
              lines: [
                c.createdAt,
                c.channelsText,
                'Sent ${c.sent} · Failed ${c.failed}',
              ],
              onResume: c.canResume ? () => _resume(context, p, c.id) : null,
              resuming: p.activeId == c.id,
            ),
        ],
      );
    }
    return NotifCard(title: 'Send history', children: [body]);
  }

  @override
  Widget build(BuildContext context) {
    final p = context.watch<CustomNotificationProvider>();
    final pad = Responsive.pagePadding(context);
    final reach = p.preview;
    return Column(
      children: [
        if (p.metaLoading || p.previewing)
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
                _audienceCard(p),
                _channelsCard(p),
                _recipientsCard(p),
                _messageCard(p),
                if (reach != null) _reachCard(reach),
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
                  p.sendBlocker ??
                      '${p.recipientSummary} · ${p.channelSummary}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: p.sendBlocker == null
                      ? const TextStyle(fontWeight: FontWeight.w700)
                      : notifMuted,
                ),
              ),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: p.busy || p.previewing
                          ? null
                          : () => _preview(context, p),
                      style: OutlinedButton.styleFrom(
                        minimumSize: const Size.fromHeight(50),
                      ),
                      child: p.previewing
                          ? const CupertinoActivityIndicator()
                          : const Text('Preview reach'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: NotifPrimaryButton(
                      label: 'Send',
                      icon: CupertinoIcons.paperplane_fill,
                      busy: p.sending,
                      onPressed: p.canSend ? () => _send(context, p) : null,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}