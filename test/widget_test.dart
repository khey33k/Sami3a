import 'package:flutter_test/flutter_test.dart';
import 'package:quran_shazam/main.dart';

void main() {
  testWidgets('Sami3aApp renders Shazam-style home screen and bottom navigation',
      (WidgetTester tester) async {
    await tester.pumpWidget(const Sami3aApp());
    await tester.pump();

    expect(find.text('Toucher pour Sami3a'), findsOneWidget);
    expect(find.text('Sami3a'), findsOneWidget);
    expect(find.text('Lire'), findsOneWidget);
    expect(find.text('Écouter'), findsOneWidget);
    expect(find.text('Académie'), findsOneWidget);
  });
}
