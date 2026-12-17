import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finance_tracker/core/db/workspace_store.dart';
import 'package:finance_tracker/core/models.dart';
import 'package:finance_tracker/core/network/dio_client.dart';
import 'package:finance_tracker/core/storage/secure_store.dart';
import 'package:finance_tracker/features/auth/auth_screens.dart';
import 'package:finance_tracker/features/entries/workspace.dart';
import 'package:finance_tracker/features/group_expenses/expense_screens.dart';
import 'package:finance_tracker/features/repayments/repayment_screens.dart';
import 'package:finance_tracker/features/session/app_controller.dart';

class FormApi extends DioApi {
  final String balance;
  final writes = <String>[];
  FormApi({this.balance = '-100'}) : super(SecureStore());
  @override
  Future<dynamic> call(
    String method,
    String path, {
    Json? data,
    Json? query,
    String? idempotencyKey,
  }) async {
    if (method != 'GET') writes.add(path);
    if (path.endsWith('/balances')) return {};
    return {
      'id': 'g',
      'name': 'Trip',
      'currency': 'USD',
      'accessMode': 'full',
      'myBalance': balance,
      'members': [
        {'userId': 'me', 'displayName': 'Me', 'status': 'active'},
        {
          'userId': 'friend',
          'displayName': 'Active Friend',
          'status': 'active',
        },
        {'userId': 'left', 'displayName': 'Former Member', 'status': 'left'},
      ],
    };
  }
}

Future<AppController> mount(
  WidgetTester tester,
  Widget screen,
  FormApi api, {
  bool foreign = false,
}) async {
  tester.view.physicalSize = const Size(600, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final w = Workspace(MemoryWorkspaceStore());
  await w.initialize();
  await w.transaction((d) {
    d.settings['user'] = {'id': 'me', 'displayName': 'Me'};
  });
  if (foreign) api.credentials = {'foreignWorkspace': true};
  final app = AppController(w, api);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [appProvider.overrideWith((ref) => app)],
      child: MaterialApp(home: screen),
    ),
  );
  await tester.pumpAndSettle();
  return app;
}

Future<void> unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox());
  await tester.pump();
}

void main() {
  testWidgets('foreign workspace offers online data and hides merge', (
    tester,
  ) async {
    await mount(tester, const DataChoiceScreen(), FormApi(), foreign: true);
    expect(find.text('Merge records'), findsNothing);
    expect(find.text('Use online data'), findsOneWidget);
    expect(
      find.text('These phone records belong to another account'),
      findsOneWidget,
    );
    expect(find.textContaining('0 unsynced changes'), findsOneWidget);
    await unmount(tester);
  });

  testWidgets('new shared expenses exclude former members', (tester) async {
    await mount(tester, const SharedExpenseFormScreen('g'), FormApi());
    expect(find.text('Former Member'), findsNothing);
    expect(find.text('Active Friend'), findsOneWidget);
    expect(find.byType(CheckboxListTile), findsNWidgets(2));
    await unmount(tester);
  });

  testWidgets('repayment form disables submission when there is no debt', (
    tester,
  ) async {
    await mount(tester, const RepaymentFormScreen('g'), FormApi(balance: '0'));
    expect(find.text("You don't owe anyone in this group"), findsOneWidget);
    final button = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Record repayment'),
    );
    expect(button.onPressed, isNull);
    await unmount(tester);
  });

  testWidgets('repayment rejects excess debt before sending a write', (
    tester,
  ) async {
    final api = FormApi();
    await mount(
      tester,
      const RepaymentFormScreen('g', receiver: 'friend'),
      api,
    );
    await tester.tap(find.byType(DropdownButtonFormField<String>));
    await tester.pumpAndSettle();
    expect(find.text('Former Member'), findsNothing);
    await tester.tap(find.text('Active Friend').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, '101');
    await tester.ensureVisible(
      find.widgetWithText(FilledButton, 'Record repayment'),
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Record repayment'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('The amount exceeds what you owe.'),
      findsOneWidget,
    );
    expect(api.writes, isEmpty);
    await unmount(tester);
  });
}
