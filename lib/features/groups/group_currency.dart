import '../../core/models.dart';
import '../../core/money/money.dart';

final _marker = RegExp(r'\n?\[ft:currency=([A-Z]{3})\]');
String visibleDescription(Json group) =>
    (group['description'] ?? '').toString().replaceAll(_marker, '').trim();

String encodeDescription(String text, String code) {
  Currency.of(code);
  final visible = visibleDescription({'description': text});
  if (visible.length > 480) {
    throw const FormatException('Use a description of at most 480 characters.');
  }
  return '$visible\n[ft:currency=$code]';
}

String groupCurrency(Json group, {Json? settings}) {
  final matches = _marker.allMatches((group['description'] ?? '').toString());
  final marked = matches.lastOrNull?.group(1);
  final stored = asMap(settings?['groupCurrency'])[group['id']];
  for (final code in [marked, stored, group['currency'], 'USD']) {
    if (Currency.supported.any((c) => c.code == code)) return code as String;
  }
  return 'USD';
}

bool activeMember(Json member) =>
    (member['status'] ?? 'active').toString().toLowerCase() == 'active';
