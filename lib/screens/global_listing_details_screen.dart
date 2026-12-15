import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/global_utils.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../core/app_theme.dart';
import '../models/global_listing_model.dart';
import '../providers/global_listing_provider.dart';
import '../services/global_service.dart';
import '../widgets/global_widgets.dart';

class GlobalListingDetailsScreen extends StatelessWidget {
  const GlobalListingDetailsScreen({super.key, required this.id, this.initial});
  final String id;

  /// Listing from the list, shown immediately while details load.
  final GlobalListing? initial;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => GlobalListingDetailProvider(
            c.read<GlobalService>(), id,
            initial: initial)
          ..load(),
        child: const _Body(),
      );
}

class _Body extends StatefulWidget {
  const _Body();

  @override
  State<_Body> createState() => _BodyState();
}

class _BodyState extends State<_Body> {
  final _page = PageController();
  int _index = 0;

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  void _viewer(List<String> gallery, int start) => Navigator.push(
        context,
        PageRouteBuilder(
          opaque: false,
          fullscreenDialog: true,
          pageBuilder: (_, _, _) => _PhotoViewer(gallery: gallery, start: start),
          transitionsBuilder: (_, a, _, child) =>
              FadeTransition(opacity: a, child: child),
        ),
      );

  Future<void> _share(GlobalListing l) async {
    final text = [
      l.title,
      '${l.purposeLabel} · ${l.priceLabel}',
      if (l.address != null) l.address!,
      if (l.url != null) l.url!,
    ].join('\n');
    await SharePlus.instance.share(ShareParams(text: text, subject: l.title));
  }

  @override
  Widget build(BuildContext context) {
    final data = context.watch<GlobalListingDetailProvider>();
    final l = data.listing;

    if (l == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Listing')),
        body: data.loading
            ? const Center(child: CupertinoActivityIndicator())
            : Center(
                child: GlobalErrorBox(data.error ?? 'Listing not found',
                    onRetry: data.load)),
      );
    }

    final gallery = l.gallery;
    final facts = <(String, String)>[
      ('Country', l.country ?? '—'),
      ('Location', l.address ?? '—'),
      ('Type', titleCase(l.type).isEmpty ? '—' : titleCase(l.type)),
      ('Property type',
          titleCase(l.subtype).isEmpty ? '—' : titleCase(l.subtype)),
      ('Bedrooms', l.bedrooms?.toString() ?? '—'),
      ('Bathrooms', l.bathrooms?.toString() ?? '—'),
      ('Size', l.sqmLabel),
      ('Source', l.source ?? '—'),
    ];
    final typeLine = [l.kind, titleCase(l.type)]
        .where((e) => e.isNotEmpty)
        .toSet()
        .join(' · ');

    return Scaffold(
      bottomNavigationBar: l.url == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14))),
                  onPressed: () => openUrl(l.url!),
                  icon: const Icon(CupertinoIcons.arrow_up_right_square),
                  label: const Text('Open source listing',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
            ),
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: gallery.isEmpty ? 0 : 300,
          backgroundColor: AppColors.card,
          automaticallyImplyLeading: false,
          leadingWidth: 56,
          leading: _RoundButton(
              icon: CupertinoIcons.back,
              onTap: () => Navigator.maybePop(context)),
          actions: [
            _RoundButton(
                icon: CupertinoIcons.share, onTap: () => _share(l)),
            const SizedBox(width: 12),
          ],
          flexibleSpace: gallery.isEmpty
              ? null
              : FlexibleSpaceBar(
                  background: Stack(fit: StackFit.expand, children: [
                    PageView.builder(
                      controller: _page,
                      itemCount: gallery.length,
                      onPageChanged: (i) => setState(() => _index = i),
                      itemBuilder: (_, i) => GestureDetector(
                        onTap: () => _viewer(gallery, i),
                        child: GlobalImage(gallery[i]),
                      ),
                    ),
                    if (gallery.length > 1)
                      Positioned(
                        right: 14,
                        bottom: 14,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.black54,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('${_index + 1} / ${gallery.length}',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ),
                  ]),
                ),
        ),
        SliverToBoxAdapter(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 800),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (data.error != null) GlobalErrorBox(data.error!),
                      Row(children: [
                        const Icon(CupertinoIcons.globe,
                            size: 15, color: AppColors.goldDark),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                              '${l.purposeLabel}'
                              '${typeLine.isEmpty ? '' : ' · $typeLine'}',
                              style: const TextStyle(
                                  color: AppColors.goldDark,
                                  fontWeight: FontWeight.w800)),
                        ),
                        if (data.loading)
                          const CupertinoActivityIndicator(radius: 8),
                      ]),
                      const SizedBox(height: 6),
                      Text(l.priceLabel,
                          style: const TextStyle(
                              fontSize: 26, fontWeight: FontWeight.w900)),
                      if (l.localPriceLabel != null && l.priceUsd != null)
                        Text('≈ ${l.usdLabel}',
                            style: const TextStyle(color: AppColors.muted)),
                      const SizedBox(height: 4),
                      Text(l.title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      const SizedBox(height: 14),
                      _Stats(l),
                      const SizedBox(height: 14),
                      SectionCard(
                        title: 'Location',
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Icon(CupertinoIcons.location_solid,
                                        size: 18, color: AppColors.goldDark),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                                l.address ??
                                                    l.country ??
                                                    'Location unavailable',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.w700)),
                                            if (l.country != null &&
                                                l.address != null)
                                              Text(l.country!,
                                                  style: const TextStyle(
                                                      color:
                                                          AppColors.muted)),
                                          ]),
                                    ),
                                  ]),
                              if (l.hasLocation) ...[
                                const SizedBox(height: 12),
                                SizedBox(
                                  width: double.infinity,
                                  child: OutlinedButton.icon(
                                    onPressed: () => openInMaps(
                                        l.latitude!, l.longitude!, l.title),
                                    icon: const Icon(
                                        CupertinoIcons.map_pin_ellipse),
                                    label: const Text('Open in Maps'),
                                  ),
                                ),
                              ],
                            ]),
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        title: 'Property facts',
                        child: Wrap(
                          runSpacing: 4,
                          children: [
                            for (final f in facts)
                              FractionallySizedBox(
                                widthFactor: 0.5,
                                child: LabelValue(f.$1, f.$2),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),
                      SectionCard(
                        title: 'About',
                        child: Text(
                          '${l.title}'
                          '${l.source != null ? ' listed by ${l.source}' : ''}.'
                          '${l.address != null ? ' Located in ${l.address}.' : ''}',
                          style: const TextStyle(
                              color: AppColors.muted, height: 1.4),
                        ),
                      ),
                      const SizedBox(height: 12),
                    ]),
              ),
            ),
          ),
        ),
      ]),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          color: Colors.black45,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
        ),
      );
}

class _Stats extends StatelessWidget {
  const _Stats(this.l);
  final GlobalListing l;

  Widget _cell(IconData icon, String value, String label) => Expanded(
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(children: [
            Icon(icon, color: AppColors.goldDark, size: 22),
            const SizedBox(height: 6),
            Text(value,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontWeight: FontWeight.w800, fontSize: 14.5)),
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 11.5)),
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) => Row(children: [
        _cell(Icons.bed_outlined, '${l.bedrooms ?? '—'}', 'Beds'),
        const SizedBox(width: 8),
        _cell(Icons.bathtub_outlined, '${l.bathrooms ?? '—'}', 'Baths'),
        const SizedBox(width: 8),
        _cell(Icons.square_foot, l.sqm == null ? '—' : formatNumber(l.sqm!),
            'sqm'),
        const SizedBox(width: 8),
        _cell(Icons.apartment, l.kind.isEmpty ? 'Property' : l.kind, 'Type'),
      ]);
}

/// Fullscreen swipe + pinch-to-zoom photo viewer.
class _PhotoViewer extends StatefulWidget {
  const _PhotoViewer({required this.gallery, required this.start});
  final List<String> gallery;
  final int start;

  @override
  State<_PhotoViewer> createState() => _PhotoViewerState();
}

class _PhotoViewerState extends State<_PhotoViewer> {
  late final _controller = PageController(initialPage: widget.start);
  late int _index = widget.start;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          PageView.builder(
            controller: _controller,
            itemCount: widget.gallery.length,
            onPageChanged: (i) => setState(() => _index = i),
            itemBuilder: (_, i) => InteractiveViewer(
              minScale: 1,
              maxScale: 4,
              child: Center(
                child: GlobalImage(widget.gallery[i], fit: BoxFit.contain),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(8),
              child: Row(children: [
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(CupertinoIcons.xmark_circle_fill,
                      color: Colors.white, size: 30),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white24,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text('${_index + 1} / ${widget.gallery.length}',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 8),
              ]),
            ),
          ),
        ]),
      );
}