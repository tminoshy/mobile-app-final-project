import 'db/workspace_store.dart';
import 'models.dart';
import 'money/money.dart';

void rememberCurrency(WorkspaceData d, String type, String id, String code) {
  Currency.of(code);
  final registry = asMap(d.settings['recordCurrency']);
  registry['$type:$id'] = code;
  d.settings['recordCurrency'] = registry;
}

void forgetCurrency(WorkspaceData d, String type, String id) {
  final registry = asMap(d.settings['recordCurrency']);
  registry.remove('$type:$id');
  d.settings['recordCurrency'] = registry;
}

String? localCurrency(WorkspaceData d, String type, String id) =>
    asMap(d.settings['recordCurrency'])['$type:$id'] as String?;

void rememberRecordCurrencies(WorkspaceData d) {
  for (final type in ['entry', 'bucket']) {
    for (final record in d.records(type).values) {
      if (record['currency'] != null) {
        rememberCurrency(
          d,
          type,
          record['id'] as String,
          record['currency'] as String,
        );
      }
    }
  }
}

void restoreRecordCurrencies(WorkspaceData d) {
  final registry = asMap(d.settings['recordCurrency']);
  registry.removeWhere((key, _) {
    final parts = key.split(':');
    return parts.length != 2 || !d.records(parts[0]).containsKey(parts[1]);
  });
  d.settings['recordCurrency'] = registry;
  for (final type in ['entry', 'bucket']) {
    for (final record in d.records(type).values) {
      record['currency'] =
          localCurrency(d, type, record['id'] as String) ??
          (type == 'entry'
              ? asMap(d.settings['groupCurrency'])[asMap(
                  record['shared'],
                )['groupId']]
              : null) ??
          record['currency'] ??
          'USD';
    }
  }
}
