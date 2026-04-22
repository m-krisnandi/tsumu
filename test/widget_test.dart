import 'package:flutter_test/flutter_test.dart';
import 'package:tsumu/main.dart';
import 'package:provider/provider.dart';
import 'package:tsumu/core/utils/app_provider.dart';

void main() {
  testWidgets('App renders without crashing', (WidgetTester tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppProvider(),
        child: const TsumuApp(),
      ),
    );

    expect(find.text('Tsumu'), findsOneWidget);
  });
}
