import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:quizarena/core/widgets/state_view.dart';

void main() {
  testWidgets('smoke: StateView loading s\'affiche', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StateView(
            status: ViewStatus.loading,
            contentBuilder: (_) => const Text('content'),
          ),
        ),
      ),
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
  });
}
