import 'package:property_operation_executive_app/screens/global_constants.dart';
import 'package:property_operation_executive_app/screens/global_utils.dart';


class GlobalListing {
  GlobalListing.fromJson(Map<String, dynamic> j)
      : id = '${j['id'] ?? ''}',
        title = parseStr(j['title']) ?? 'Listing',
        priceUsd = parseDouble(j['price_usd']),
        originalPrice = parseDouble(j['original_price']),
        originalCurrency = parseStr(j['original_currency']),
        transaction = parseStr(j['transaction']) ?? 'sale',
        type = parseStr(j['type']),
        subtype = parseStr(j['property_subtype']),
        bedrooms = parseInt(j['bedrooms']),
        bathrooms = parseInt(j['bathrooms']),
        sqm = parseDouble(j['sqm']),
        address = parseStr(j['address']),
        country = parseStr(j['country']),
        latitude = parseDouble(j['latitude']),
        longitude = parseDouble(j['longitude']),
        coverImage = parseStr(j['cover_image']),
        images = [
          if (j['images'] is List)
            for (final e in j['images'] as List)
              if (parseStr(e) != null) parseStr(e)!,
        ],
        source = parseStr(j['source']),
        url = parseStr(j['url']);

  final String id, title, transaction;
  final double? priceUsd, originalPrice, sqm, latitude, longitude;
  final String? originalCurrency, type, subtype, address, country;
  final String? coverImage, source, url;
  final int? bedrooms, bathrooms;
  final List<String> images;

  bool get isRent => transaction == 'rent';
  String get purposeLabel => isRent ? 'For Rent' : 'For Sale';

  /// Property subtype, else type.
  String get kind => titleCase(subtype ?? type);

  String get locationText => address ?? country ?? '—';

  bool get hasLocation =>
      latitude != null &&
      longitude != null &&
      !(latitude == 0 && longitude == 0);

  String get usdLabel => formatMoney(priceUsd);

  String? get localPriceLabel =>
      originalPrice != null && originalCurrency != null
          ? formatMoney(originalPrice, originalCurrency!)
          : null;

  /// Local currency when the source gave one, otherwise USD.
  String get priceLabel => localPriceLabel ?? usdLabel;

  String get sqmLabel => sqm == null ? '—' : '${formatNumber(sqm!)} sqm';

  String get coverUrl =>
      globalImageUrl(coverImage ?? (images.isNotEmpty ? images.first : null));

  /// Absolute URLs of every photo, cover first when there are no images.
  List<String> get gallery {
    final raw = images.isNotEmpty
        ? images
        : [if (coverImage != null) coverImage!];
    final seen = <String>{};
    return [
      for (final r in raw)
        if (globalImageUrl(r).isNotEmpty && seen.add(globalImageUrl(r)))
          globalImageUrl(r),
    ];
  }
}

class LookupOption {
  const LookupOption(this.value, this.label, [this.count]);
  final String value, label;
  final int? count;
}

/// Filter dropdown data from /untera/listings/filters.
class GlobalLookups {
  const GlobalLookups({
    required this.defaultCountry,
    required this.countries,
    required this.transactions,
    required this.types,
    required this.subtypes,
    required this.minBeds,
    required this.minBaths,
    required this.sorts,
  });

  final String defaultCountry;
  final List<LookupOption> countries,
      transactions,
      types,
      subtypes,
      minBeds,
      minBaths,
      sorts;

  static List<LookupOption> _fromRecords(List<(String, String)> r) =>
      [for (final e in r) LookupOption(e.$1, e.$2)];

  factory GlobalLookups.fallback() => GlobalLookups(
        defaultCountry: GlobalConstants.defaultCountry,
        countries: const [
          LookupOption(GlobalConstants.defaultCountry,
              GlobalConstants.defaultCountryLabel),
        ],
        transactions: _fromRecords(GlobalConstants.transactions),
        types: _fromRecords(GlobalConstants.types),
        subtypes: _fromRecords(GlobalConstants.subtypes),
        minBeds: _fromRecords(GlobalConstants.minBeds),
        minBaths: _fromRecords(GlobalConstants.minBaths),
        sorts: _fromRecords(GlobalConstants.sorts),
      );

  static List<LookupOption> _list(dynamic v, List<LookupOption> fallback,
      {bool ensureAny = false}) {
    if (v is! List || v.isEmpty) return fallback;
    final out = [
      for (final e in v.whereType<Map>())
        LookupOption('${e['value'] ?? ''}', '${e['label'] ?? e['value'] ?? ''}',
            parseInt(e['listing_count'])),
    ];
    if (out.isEmpty) return fallback;
    if (ensureAny && !out.any((o) => o.value.isEmpty)) {
      out.insert(0, const LookupOption('', 'Any'));
    }
    return out;
  }

  factory GlobalLookups.fromJson(Map<String, dynamic> j) {
    final d = GlobalLookups.fallback();
    return GlobalLookups(
      defaultCountry: parseStr(j['default_country']) ?? d.defaultCountry,
      countries: _list(j['countries'], d.countries),
      transactions: _list(j['transactions'], d.transactions),
      types: _list(j['types'], d.types, ensureAny: true),
      subtypes: _list(j['property_subtypes'], d.subtypes, ensureAny: true),
      minBeds: _list(j['min_beds'], d.minBeds, ensureAny: true),
      minBaths: _list(j['min_baths'], d.minBaths, ensureAny: true),
      sorts: _list(j['sorts'], d.sorts),
    );
  }

  String countryLabel(String code) {
    for (final c in countries) {
      if (c.value == code) return c.label;
    }
    return code;
  }

  String sortLabel(String value) {
    for (final s in sorts) {
      if (s.value == value) return s.label;
    }
    return value;
  }
}

/// Search filters. Immutable, so the filter sheet can edit a copy.
class GlobalFilters {
  const GlobalFilters({
    this.country = GlobalConstants.defaultCountry,
    this.location = '',
    this.transaction = '',
    this.type = '',
    this.subtype = '',
    this.minPrice = '',
    this.maxPrice = '',
    this.minSqm = '',
    this.maxSqm = '',
    this.minBeds = '',
    this.minBaths = '',
    this.sort = GlobalConstants.defaultSort,
  });

  final String country, location, transaction, type, subtype;
  final String minPrice, maxPrice, minSqm, maxSqm, minBeds, minBaths, sort;

  GlobalFilters copyWith({
    String? country,
    String? location,
    String? transaction,
    String? type,
    String? subtype,
    String? minPrice,
    String? maxPrice,
    String? minSqm,
    String? maxSqm,
    String? minBeds,
    String? minBaths,
    String? sort,
  }) =>
      GlobalFilters(
        country: country ?? this.country,
        location: location ?? this.location,
        transaction: transaction ?? this.transaction,
        type: type ?? this.type,
        subtype: subtype ?? this.subtype,
        minPrice: minPrice ?? this.minPrice,
        maxPrice: maxPrice ?? this.maxPrice,
        minSqm: minSqm ?? this.minSqm,
        maxSqm: maxSqm ?? this.maxSqm,
        minBeds: minBeds ?? this.minBeds,
        minBaths: minBaths ?? this.minBaths,
        sort: sort ?? this.sort,
      );

  /// Filters set in the sheet (country, location and sort are shown elsewhere).
  int get activeCount => [
        type, subtype, minPrice, maxPrice, minSqm, maxSqm, minBeds, minBaths,
      ].where((e) => e.trim().isNotEmpty).length;

  /// Request body for /untera/listings/search. Empty values are left out.
  Map<String, dynamic> toBody(int page, int pageSize) {
    final body = <String, dynamic>{
      'country': country.isEmpty ? GlobalConstants.defaultCountry : country,
      'page': page,
      'pageSize': pageSize,
      'sort': sort.isEmpty ? GlobalConstants.defaultSort : sort,
    };
    void text(String key, String v) {
      if (v.trim().isNotEmpty) body[key] = v.trim();
    }

    void number(String key, String v) {
      final n = num.tryParse(v.trim());
      if (n != null) body[key] = n;
    }

    text('location', location);
    text('transaction', transaction);
    text('type', type);
    text('subtype', subtype);
    number('minPrice', minPrice);
    number('maxPrice', maxPrice);
    number('minSqm', minSqm);
    number('maxSqm', maxSqm);
    number('minBeds', minBeds);
    number('minBaths', minBaths);
    return body;
  }
}

class GlobalListingPage {
  const GlobalListingPage(this.items, this.total, this.hasMore);
  final List<GlobalListing> items;
  final int total;
  final bool hasMore;
}