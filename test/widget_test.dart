import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:secret_santa_clafoss/app.dart';
import 'package:secret_santa_clafoss/state/app_state.dart';

void main() {
  testWidgets('Home mostra Crea stanza / Unisciti', (WidgetTester tester) async {
    final state = AppState();
    await tester.pumpWidget(
      ChangeNotifierProvider<AppState>.value(
        value: state,
        child: const SecretSantaApp(),
      ),
    );
    await tester.pump();

    expect(find.text('Crea stanza'), findsOneWidget);
    expect(find.text('Unisciti a una stanza'), findsOneWidget);
  });
}