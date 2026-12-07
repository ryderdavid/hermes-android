import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import '../test/support/mcp_oauth_fixture.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('device loopback to profiled ticketed gateway (synthetic peer)', (
    tester,
  ) async {
    await tester.runAsync(happySocketFlow);
  });
}
