import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/global_constants.dart';
import 'package:property_operation_executive_app/screens/global_enquiries_details_screen.dart';
import 'package:property_operation_executive_app/screens/global_utils.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/building_model.dart';
import '../models/global_enquiry_model.dart';
import '../providers/global_enquiry_provider.dart';
import '../widgets/global_widgets.dart';
import '../widgets/picker.dart';

/// Opened from More. Needs a GlobalEnquiryProvider above it
/// (MoreScreen passes the shell's provider in with `.value`).
class GlobalEnquiriesScreen extends StatefulWidget {
  const GlobalEnquiriesScreen({super.key});

  @override
  State<GlobalEnquiriesScreen> createState() => _GlobalEnquiriesScreenState();
}

class _GlobalEnquiriesScreenState extends State<GlobalEnquiriesScreen> {
  final _scroll = ScrollController();
  late final TextEditingController _search;

  @override
  void initState() {
    super.initState();
    _search =
        TextEditingController(text: context.read<GlobalEnquiryProvider>().search);
    _scroll.addListener(() {
      if (_scroll.hasClients &&
          _scroll.position.pixels >= _scroll.position.maxScrollExtent - 500) {
        context.read<GlobalEnquiryProvider>().loadMore();
      }
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GlobalEnquiryProvider>().refresh();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _pickEnquirer(GlobalEnquiryProvider data) async {
    final picked = await showPicker(context, 'enquirer', [
      for (final e in GlobalConstants.enquirerTypes.entries)
        Option(e.key, e.value),
    ]);
    if (picked != null) await data.setEnquirerType('${picked.value}');
  }

  Future<void> _open(GlobalEnquiryProvider data, EnquiryRow r) async {
    await Navigator.push(
      context,
      CupertinoPageRoute(builder: (_) => GlobalEnquiryDetailsScreen(id: r.id)),
    );
    if (mounted) data.refresh(); // status / notes may have changed
  }

  Widget _stat(GlobalEnquiryProvider data, String label, int value,
      Color color, String? status) {
    final selected = status != null && data.status == status;
    return Expanded(
      child: GestureDetector(
        onTap: status == null ? null : () => data.setStatus(status),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.14) : AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
                color: selected ? color : AppColors.border,
                width: selected ? 1.4 : 1),
          ),
          child: Column(children: [
            Text('$value',
                style: TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w900, color: color)),
            const SizedBox(height: 2),
            Text(label,
                maxLines: 1,
                style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
          ]),
        ),
      ),
    );
  }

  Widget _header(GlobalEnquiryProvider data) {
    final s = data.summary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          _stat(data, 'Pending', s.pending, AppColors.goldDark, 'pending'),
          const SizedBox(width: 8),
          _stat(data, 'Open', s.open, AppColors.success, 'open'),
          const SizedBox(width: 8),
          _stat(data, 'Closed', s.closed, AppColors.danger, 'closed'),
          const SizedBox(width: 8),
          _stat(data, 'Alerts', s.unread, AppColors.ink, null),
        ]),
        const SizedBox(height: 12),
        CupertinoSearchTextField(
          controller: _search,
          placeholder: 'Name, email, listing…',
          onSubmitted: data.setSearch,
          onSuffixTap: () {
            _search.clear();
            data.setSearch('');
          },
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final st in GlobalConstants.enquiryStatuses)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(
                      '${titleCase(st)}${st == 'all' ? '' : ' (${s.count(st)})'}'),
                  selected: data.status == st,
                  onSelected: (_) => data.setStatus(st),
                ),
              ),
            FilterChip(
              avatar: const Icon(CupertinoIcons.person_2, size: 16),
              selected: data.enquirerType.isNotEmpty,
              label: Text(data.enquirerType.isEmpty
                  ? 'Enquirer'
                  : GlobalConstants.enquirerTypes[data.enquirerType] ??
                      data.enquirerType),
              onSelected: (_) => _pickEnquirer(data),
            ),
          ]),
        ),
        const SizedBox(height: 10),
      ]),
    );
  }

  Widget _card(GlobalEnquiryProvider data, EnquiryRow r) {
    final l = r.listing;
    final place = [l?.address, l?.country].whereType<String>().join(' · ');
    final price = l == null || l.priceLabel == '—' ? '' : l.priceLabel;
    return Card(
      color: AppColors.card,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => _open(data, r),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: SizedBox(
                    width: 64, height: 64, child: GlobalImage(l?.coverUrl ?? '')),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l?.title ?? 'Global listing',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w800)),
                      if (place.isNotEmpty)
                        Text(place,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      if (price.isNotEmpty)
                        Text(price,
                            style: const TextStyle(
                                color: AppColors.goldDark,
                                fontWeight: FontWeight.w800,
                                fontSize: 13)),
                    ]),
              ),
              const SizedBox(width: 8),
              EnquiryStatusPill(r.status),
            ]),
            const Divider(height: 22, color: AppColors.border),
            Row(children: [
              const Icon(CupertinoIcons.person, size: 16, color: AppColors.muted),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                    [r.name ?? '—', if (r.enquirerLabel.isNotEmpty) r.enquirerLabel]
                        .join(' · '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w700)),
              ),
            ]),
            if (r.company != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: AttrText(CupertinoIcons.building_2_fill, r.company!),
              ),
            if (r.phone != null)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: AttrText(CupertinoIcons.phone, r.phone!),
              ),
            if (r.message != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(r.message!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: AppColors.muted, fontSize: 13, height: 1.3)),
              ),
            const SizedBox(height: 8),
            Row(children: [
              Expanded(
                child: Text(
                    '#${r.id}${r.createdAt == null ? '' : ' · ${formatStamp(r.createdAt)}'}',
                    style:
                        const TextStyle(color: AppColors.muted, fontSize: 12)),
              ),
              if (l?.url != null)
                TextButton.icon(
                  onPressed: () => openUrl(l!.url!),
                  icon: const Icon(CupertinoIcons.arrow_up_right_square,
                      size: 16),
                  label: const Text('Source'),
                ),
              const Icon(Icons.chevron_right, color: AppColors.muted),
            ]),
          ]),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<GlobalEnquiryProvider>();
    return Scaffold(
      appBar: AppBar(
        title: Text(data.summary.total > 0
            ? 'Global enquiries (${data.summary.total})'
            : 'Global enquiries'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: data.loading ? null : data.refresh,
            icon: const Icon(CupertinoIcons.refresh),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800),
          child: RefreshIndicator.adaptive(
            color: AppColors.goldDark,
            onRefresh: data.refresh,
            child: CustomScrollView(
              controller: _scroll,
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverToBoxAdapter(child: _header(data)),
                if (data.error != null)
                  SliverToBoxAdapter(
                      child:
                          GlobalErrorBox(data.error!, onRetry: data.refresh)),
                if (data.items.isEmpty && data.loading)
                  const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Padding(
                        padding: EdgeInsets.only(top: 80),
                        child: Center(child: CupertinoActivityIndicator()),
                      ))
                else if (data.items.isEmpty && data.error == null)
                  const SliverToBoxAdapter(
                      child: GlobalEmpty('No enquiries found.',
                          icon: CupertinoIcons.chat_bubble_2))
                else
                  SliverList.builder(
                    itemCount: data.items.length,
                    itemBuilder: (_, i) => _card(data, data.items[i]),
                  ),
                if (data.items.isNotEmpty)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Center(
                        child: data.loading
                            ? const CupertinoActivityIndicator()
                            : data.hasMore
                                ? TextButton(
                                    onPressed: data.loadMore,
                                    child: const Text('Load more'))
                                : const SizedBox.shrink(),
                      ),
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