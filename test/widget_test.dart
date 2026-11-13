import 'package:flutter_test/flutter_test.dart';
import 'package:tricora/app/tricora_app.dart';

void main() {
  testWidgets('TriCora sign-in screen renders', (tester) async {
    await tester.pumpWidget(const TriCoraApp());
    expect(find.text('Sign in to continue'), findsOneWidget);
    expect(find.text('Passenger'), findsOneWidget);
    expect(find.text('Driver'), findsOneWidget);
    expect(find.text('Terminal'), findsOneWidget);
  });
}
