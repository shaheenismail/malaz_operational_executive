import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/global_filter_sheet.dart';
import 'package:provider/provider.dart';
import '../core/app_theme.dart';
import '../models/global_listing_model.dart';
import '../providers/global_listing_provider.dart';
import '../widgets/global_widgets.dart';
import 'global_listing_details_screen.dart';

/// Bottom-nav "Global" tab: search and browse Untera listings.
class GlobalScreen extends StatefulWidget {
  const GlobalScreen({super.key});

  @override
  State<GlobalScreen> createState() => _GlobalScreenState();
}

class _GlobalScreenState extends State<GlobalScreen> {
  final _scroll = ScrollController();
  final _search = TextEditingController();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    // Start loading when the tab is built.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<GlobalListingProvider>().init();
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 600) {
      context.read<GlobalListingProvider>().loadMore();
    }
  }

  void _open(GlobalListing l) => Navigator.push(
        context,
        CupertinoPageRoute(
            builder: (_) => GlobalListingDetailsScreen(id: l.id, initial: l)),
      );

  Future<void> _filters(GlobalListingProvider data) async {
    final next = await showGlobalFilterSheet(context,
        lookups: data.lookups, current: data.filters);
    if (next != null) {
      if (_scroll.hasClients) _scroll.jumpTo(0);
      await data.apply(next);
    }
  }

  Widget _header(GlobalListingProvider data) {
    final f = data.filters;
    final l = data.lookups;
    final shown = data.items.length;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CupertinoSearchTextField(
          controller: _search,
          placeholder: 'Location — city, area, region…',
          onSubmitted: (v) {
            if (_scroll.hasClients) _scroll.jumpTo(0);
            data.setLocation(v);
          },
          onSuffixTap: () {
            _search.clear();
            data.setLocation('');
          },
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 38,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            for (final t in [
              const LookupOption('', 'All'),
              ...l.transactions,
            ])
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(t.label),
                  selected: f.transaction == t.value,
                  onSelected: (_) => data.setTransaction(t.value),
                ),
              ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ActionChip(
                avatar: const Icon(CupertinoIcons.globe, size: 16),
                label: Text(l.countryLabel(f.country)),
                onPressed: () => _filters(data),
              ),
            ),
            PopupMenuButton<String>(
              tooltip: 'Sort',
              onSelected: data.setSort,
              itemBuilder: (_) => [
                for (final s in l.sorts)
                  CheckedPopupMenuItem(
                      value: s.value,
                      checked: s.value == f.sort,
                      child: Text(s.label)),
              ],
              child: Chip(
                avatar: const Icon(Icons.swap_vert, size: 16),
                label: Text(l.sortLabel(f.sort)),
              ),
            ),
          ]),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: Text(
              data.loading && data.items.isEmpty
                  ? 'Searching…'
                  : '$shown of ${data.total} listings',
              style: const TextStyle(
                  color: AppColors.muted, fontWeight: FontWeight.w600),
            ),
          ),
          CupertinoSlidingSegmentedControl<GlobalViewMode>(
            groupValue: data.view,
            onValueChanged: (v) {
              if (v != null) data.setView(v);
            },
            children: const {
              GlobalViewMode.grid: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(CupertinoIcons.square_grid_2x2, size: 18)),
              GlobalViewMode.list: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(CupertinoIcons.list_bullet, size: 18)),
              GlobalViewMode.map: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10),
                  child: Icon(CupertinoIcons.map, size: 18)),
            },
          ),
        ]),
        const SizedBox(height: 10),
      ]),
    );
  }

  Widget _item(GlobalListingProvider data, GlobalListing l) {
    switch (data.view) {
      case GlobalViewMode.list:
        return ListingTile(listing: l, onTap: () => _open(l));
      case GlobalViewMode.map:
        return ListingMapTile(
          listing: l,
          onTap: () => _open(l),
        );
      case GlobalViewMode.grid:
        return ListingCard(listing: l, onTap: () => _open(l));
    }
  }

  List<Widget> _rows(GlobalListingProvider data, int columns) {
    final items = data.items;
    final rows = <Widget>[];
    for (var i = 0; i < items.length; i += columns) {
      rows.add(Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          for (var c = 0; c < columns; c++) ...[
            if (c > 0) const SizedBox(width: 12),
            Expanded(
              child: i + c < items.length
                  ? _item(data, items[i + c])
                  : const SizedBox.shrink(),
            ),
          ],
        ]),
      ));
    }
    return rows;
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<GlobalListingProvider>();
    final filterCount = data.filters.activeCount;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Global'),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: data.loading ? null : data.refresh,
            icon: const Icon(CupertinoIcons.refresh),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: IconButton(
              tooltip: 'Filters',
              onPressed: () => _filters(data),
              icon: Badge(
                isLabelVisible: filterCount > 0,
                label: Text('$filterCount'),
                backgroundColor: AppColors.goldDark,
                child: const Icon(CupertinoIcons.slider_horizontal_3),
              ),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1000),
          child: LayoutBuilder(builder: (context, box) {
            final columns = box.maxWidth >= 700 ? 2 : 1;
            return RefreshIndicator.adaptive(
              color: AppColors.goldDark,
              onRefresh: data.refresh,
              child: CustomScrollView(
                controller: _scroll,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(child: _header(data)),
                  if (data.error != null)
                    SliverToBoxAdapter(
                        child: GlobalErrorBox(data.error!,
                            onRetry: data.refresh)),
                  if (data.items.isEmpty && (data.loading || !data.initialised))
                    const SliverFillRemaining(
                        hasScrollBody: false,
                        child: Padding(
                          padding: EdgeInsets.only(top: 80),
                          child: Center(child: CupertinoActivityIndicator()),
                        ))
                  else if (data.items.isEmpty && data.error == null)
                    const SliverToBoxAdapter(
                        child: GlobalEmpty('No Global listings found.\n'
                            'Try changing the location or filters.'))
                  else
                    SliverList(
                        delegate: SliverChildListDelegate(
                            _rows(data, columns))),
                  if (data.items.isNotEmpty)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        child: Center(
                          child: data.loading
                              ? const CupertinoActivityIndicator()
                              : data.hasMore
                                  ? TextButton(
                                      onPressed: data.loadMore,
                                      child: const Text('Load more'))
                                  : const Text('You have reached the end',
                                      style: TextStyle(
                                          color: AppColors.muted,
                                          fontSize: 12.5)),
                        ),
                      ),
                    ),
                ],
              ),
            );
          }),
        ),
      ),
    );
  }
}