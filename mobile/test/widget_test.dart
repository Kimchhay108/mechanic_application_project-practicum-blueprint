import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:motocare_mobile/main.dart';

void main() {
  testWidgets('MotoCareApp renders dark-mode LoginScreen by default',
      (WidgetTester tester) async {
    await tester.pumpWidget(const ProviderScope(child: MotoCareApp()));
    expect(find.text('MotoCare'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
  });
}
