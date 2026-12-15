import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:property_operation_executive_app/screens/global_utils.dart';
import '../core/app_theme.dart';
import '../models/global_listing_model.dart';

/// Network image with a soft placeholder and a quiet fallback.
class GlobalImage extends StatelessWidget {
  const GlobalImage(this.url,
      {super.key, this.fit = BoxFit.cover, this.iconSize = 30});
  final String url;
  final BoxFit fit;
  final double iconSize;

  Widget _fallback() => Container(
        color: AppColors.beige,
        alignment: Alignment.center,
        child: Icon(CupertinoIcons.photo,
            size: iconSize, color: AppColors.muted.withValues(alpha: 0.6)),
      );

  @override
  Widget build(BuildContext context) {
    if (url.isEmpty) return _fallback();
    return Image.network(
      url,
      fit: fit,
      width: double.infinity,
      height: double.infinity,
      errorBuilder: (_, _, _) => _fallback(),
      loadingBuilder: (_, child, progress) => progress == null
          ? child
          : Container(
              color: AppColors.beige,
              alignment: Alignment.center,
              child: const CupertinoActivityIndicator(),
            ),
    );
  }
}

/// Small icon + text, used for beds / baths / size and meta rows.
class AttrText extends StatelessWidget {
  const AttrText(this.icon, this.text,
      {super.key, this.color = AppColors.muted, this.size = 13});
  final IconData icon;
  final String text;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: size + 2, color: color),
          const SizedBox(width: 4),
          Flexible(
            child: Text(text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: AppColors.ink,
                    fontSize: size,
                    fontWeight: FontWeight.w600)),
          ),
        ],
      );
}

/// Beds / baths / size line.
class ListingAttrs extends StatelessWidget {
  const ListingAttrs(this.l, {super.key});
  final GlobalListing l;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 14,
        runSpacing: 4,
        children: [
          AttrText(Icons.bed_outlined, '${l.bedrooms ?? '—'}'),
          AttrText(Icons.bathtub_outlined, '${l.bathrooms ?? '—'}'),
          AttrText(Icons.square_foot, l.sqmLabel),
        ],
      );
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.color = AppColors.goldDark});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(label,
            style: TextStyle(
                color: color, fontWeight: FontWeight.w700, fontSize: 12)),
      );
}

/// pending = gold, open = green, closed = red.
class EnquiryStatusPill extends StatelessWidget {
  const EnquiryStatusPill(this.status, {super.key});
  final String status;

  static Color colorOf(String s) => s == 'open'
      ? AppColors.success
      : s == 'closed'
          ? AppColors.danger
          : AppColors.goldDark;

  @override
  Widget build(BuildContext context) =>
      Pill(titleCase(status), color: colorOf(status));
}

/// Image on top, price and facts below. Used by the grid view.
class ListingCard extends StatelessWidget {
  const ListingCard({super.key, required this.listing, required this.onTap});
  final GlobalListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Card(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(fit: StackFit.expand, children: [
                GlobalImage(l.coverUrl),
                Positioned(
                  left: 10,
                  top: 10,
                  child: _Badge(l.purposeLabel,
                      l.isRent ? AppColors.goldDark : AppColors.ink),
                ),
                if (l.gallery.length > 1)
                  Positioned(
                    right: 10,
                    bottom: 10,
                    child: _Badge(
                        '${l.gallery.length} photos', Colors.black54,
                        icon: CupertinoIcons.photo_on_rectangle),
                  ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(l.priceLabel,
                      style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.goldDark)),
                  if (l.localPriceLabel != null && l.priceUsd != null)
                    Text('≈ ${l.usdLabel}',
                        style: const TextStyle(
                            color: AppColors.muted, fontSize: 12)),
                  const SizedBox(height: 4),
                  Text(l.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 15.5, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 6),
                  AttrText(CupertinoIcons.location_solid, l.locationText),
                  const SizedBox(height: 8),
                  ListingAttrs(l),
                  if (l.kind.isNotEmpty || l.source != null) ...[
                    const SizedBox(height: 10),
                    Row(children: [
                      if (l.kind.isNotEmpty) Pill(l.kind),
                      const Spacer(),
                      if (l.source != null)
                        Flexible(
                          child: Text(l.source!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12)),
                        ),
                    ]),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Compact horizontal row for list mode.
class ListingTile extends StatelessWidget {
  const ListingTile({super.key, required this.listing, required this.onTap});
  final GlobalListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Card(
      color: AppColors.card,
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 112,
          child: Row(children: [
            SizedBox(width: 112, height: 112, child: GlobalImage(l.coverUrl)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(l.priceLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: AppColors.goldDark)),
                        Text(l.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 14, fontWeight: FontWeight.w700)),
                        Text(l.locationText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                      ],
                    ),
                    Row(children: [
                      Expanded(child: ListingAttrs(l)),
                      Text(l.isRent ? 'Rent' : 'Sale',
                          style: const TextStyle(
                              color: AppColors.muted,
                              fontSize: 12,
                              fontWeight: FontWeight.w700)),
                    ]),
                  ],
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// Location-first row for map mode. Opens Apple / Google Maps.
class ListingMapTile extends StatelessWidget {
  const ListingMapTile(
      {super.key, required this.listing, required this.onTap});
  final GlobalListing listing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l = listing;
    return Card(
      color: AppColors.card,
      margin: EdgeInsets.zero,
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.fromLTRB(14, 6, 8, 6),
        leading: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: SizedBox(width: 52, height: 52, child: GlobalImage(l.coverUrl)),
        ),
        title: Text(l.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Text('${l.locationText}\n${l.priceLabel}',
            maxLines: 2, overflow: TextOverflow.ellipsis),
        isThreeLine: true,
        trailing: l.hasLocation
            ? IconButton(
                tooltip: 'Open in Maps',
                icon: const Icon(CupertinoIcons.map_pin_ellipse,
                    color: AppColors.goldDark),
                onPressed: () =>
                    openInMaps(l.latitude!, l.longitude!, l.title),
              )
            : const Icon(Icons.chevron_right, color: AppColors.muted),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color, {this.icon});
  final String text;
  final Color color;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.85),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: Colors.white),
            const SizedBox(width: 4),
          ],
          Text(text,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700)),
        ]),
      );
}

/// Titled card used on the detail screens.
class SectionCard extends StatelessWidget {
  const SectionCard(
      {super.key,
      required this.title,
      required this.child,
      this.trailing,
      this.subtitle});
  final String title;
  final String? subtitle;
  final Widget? trailing;
  final Widget child;

  @override
  Widget build(BuildContext context) => Card(
        color: AppColors.card,
        margin: EdgeInsets.zero,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w800)),
                      if (subtitle != null)
                        Text(subtitle!,
                            style: const TextStyle(
                                color: AppColors.muted, fontSize: 12.5)),
                    ],
                  ),
                ),
                if (trailing != null) trailing!,
              ]),
              const SizedBox(height: 12),
              child,
            ],
          ),
        ),
      );
}

/// Label above a value, used for facts and enquirer details.
class LabelValue extends StatelessWidget {
  const LabelValue(this.label, this.value, {super.key, this.onTap});
  final String label;
  final String? value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final has = value != null && value!.isNotEmpty;
    return InkWell(
      onTap: has ? onTap : null,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 2),
            Text(has ? value! : '—',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: onTap != null && has
                        ? AppColors.goldDark
                        : AppColors.ink)),
          ],
        ),
      ),
    );
  }
}

class GlobalEmpty extends StatelessWidget {
  const GlobalEmpty(this.message,
      {super.key, this.icon = CupertinoIcons.globe});
  final String message;
  final IconData icon;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 44, color: AppColors.border),
          const SizedBox(height: 12),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppColors.muted)),
        ]),
      );
}

class GlobalErrorBox extends StatelessWidget {
  const GlobalErrorBox(this.message, {super.key, this.onRetry});
  final String message;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
        decoration: BoxDecoration(
          color: AppColors.danger.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.danger.withValues(alpha: 0.3)),
        ),
        child: Row(children: [
          const Icon(CupertinoIcons.exclamationmark_triangle,
              color: AppColors.danger, size: 18),
          const SizedBox(width: 10),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 13.5))),
          if (onRetry != null)
            TextButton(onPressed: onRetry, child: const Text('Retry')),
        ]),
      );
}