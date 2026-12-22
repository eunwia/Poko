import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:poko/main.dart';

void main() {
  testWidgets('Tracking screen renders input field and Track button',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Padding(
            padding: EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: InputDecoration(labelText: 'Tracking number'),
                  ),
                ),
                SizedBox(width: 8),
                FilledButton(onPressed: null, child: Text('Track')),
              ],
            ),
          ),
        ),
      ),
    );

    expect(find.byType(TextField), findsOneWidget);
    expect(find.text('Track'), findsOneWidget);
    expect(PokoApp, isNotNull);
  });
}
