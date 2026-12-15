import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:baqy/features/home/presentation/widgets/budget_bottom_sheet.dart';

void main() {
  testWidgets(
    'BudgetBottomSheet.dismissIfOpen closes an open BudgetBottomSheet',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () {
                  BudgetBottomSheet.show(
                    context: context,
                    monthNumber: 12,
                    onSave: (_) async {},
                  );
                },
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      expect(find.byType(BudgetBottomSheet), findsOneWidget);

      BudgetBottomSheet.dismissIfOpen();
      await tester.pumpAndSettle();

      expect(find.byType(BudgetBottomSheet), findsNothing);
    },
  );
}
