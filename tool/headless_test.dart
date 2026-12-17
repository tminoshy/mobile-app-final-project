// Run the existing suites in flutter_tester without a VM-service connection.
// The normal runner remains `flutter test`; see tool/test_headless.sh.
import '../test/core_test.dart' as core;
import '../test/business_rules_test.dart' as business;
import '../test/business_ui_test.dart' as business_ui;
import '../test/database_test.dart' as database;
import '../test/guest_flow_test.dart' as guest;
import '../test/recurring_test.dart' as recurring;

void main() {
  core.main();
  business.main();
  business_ui.main();
  database.main();
  guest.main();
  recurring.main();
}
