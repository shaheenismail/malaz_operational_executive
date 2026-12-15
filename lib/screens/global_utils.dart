import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';
import 'global_constants.dart';

double? parseDouble(dynamic v) {
  if (v == null) return null;
  if (v is num) return v.toDouble();
  return double.tryParse('$v'.trim());
}

int? parseInt(dynamic v) => parseDouble(v)?.round();

/// Trimmed string, or null when empty / "null".
String? parseStr(dynamic v) {
  final s = v?.toString().trim();
  return (s == null || s.isEmpty || s == 'null') ? null : s;
}

/// 1234567.5 -> "1,234,567.50", 1200 -> "1,200".
String formatNumber(num v) {
  final whole = v == v.roundToDouble();
  final text = whole ? v.round().toString() : v.toStringAsFixed(2);
  final parts = text.split('.');
  final negative = parts[0].startsWith('-');
  final digits = negative ? parts[0].substring(1) : parts[0];
  final out = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) out.write(',');
    out.write(digits[i]);
  }
  return '${negative ? '-' : ''}$out${parts.length > 1 ? '.${parts[1]}' : ''}';
}

String formatMoney(num? v, [String currency = 'USD']) =>
    (v == null || v.isNaN) ? '—' : '${formatNumber(v)} $currency';

String titleCase(String? v) {
  if (v == null || v.isEmpty) return '';
  return v[0].toUpperCase() + v.substring(1);
}

/// "broker_agent" -> "Broker agent".
String humanize(String? v) => titleCase((v ?? '').replaceAll('_', ' '));

/// Absolute http(s) stays as-is; relative Untera paths get the image host.
String globalImageUrl(String? path) {
  final value = path?.trim() ?? '';
  if (value.isEmpty) return '';
  if (RegExp(r'^https?://', caseSensitive: false).hasMatch(value)) return value;
  if (value.startsWith('//')) return 'https:$value';
  return '${GlobalConstants.imageBase}/${value.replaceFirst(RegExp(r'^/'), '')}';
}

/// "2026-12-11 14:30:00" -> "11 Dec 2026, 14:30". Falls back to the raw text.
String formatStamp(String? raw) {
  const months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];
  final s = raw?.trim() ?? '';
  if (s.isEmpty) return '';
  final m = RegExp(r'^(\d{4})-(\d{2})-(\d{2})(?:[ T](\d{2}):(\d{2}))?').firstMatch(s);
  if (m == null) return s;
  final month = int.parse(m.group(2)!);
  if (month < 1 || month > 12) return s;
  final date = '${int.parse(m.group(3)!)} ${months[month - 1]} ${m.group(1)}';
  return m.group(4) == null ? date : '$date, ${m.group(4)}:${m.group(5)}';
}

Future<bool> openExternal(Uri uri) async {
  try {
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  } catch (_) {
    return false;
  }
}

Future<bool> openUrl(String url) => openExternal(Uri.parse(url));

Future<bool> callPhone(String phone) =>
    openExternal(Uri(scheme: 'tel', path: phone.replaceAll(' ', '')));

Future<bool> sendEmail(String email) =>
    openExternal(Uri(scheme: 'mailto', path: email));

/// Opens Apple Maps on iOS and Google Maps elsewhere.
Future<bool> openInMaps(double lat, double lng, String label) {
  final uri = defaultTargetPlatform == TargetPlatform.iOS
      ? Uri.parse(
          'https://maps.apple.com/?ll=$lat,$lng&q=${Uri.encodeComponent(label)}')
      : Uri.parse(
          'https://www.google.com/maps/search/?api=1&query=$lat,$lng');
  return openExternal(uri);
}