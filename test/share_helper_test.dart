import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:great_quran/core/helpers/share_helper.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ShareHelper tests', () {
    testWidgets('ShareHelper.share executes cleanly with valid context',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    ShareHelper.share(context, 'تجربة مشاركة');
                  },
                  child: const Text('مشاركة'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('مشاركة'), findsOneWidget);
      await tester.tap(find.text('مشاركة'));
      await tester.pump();
    });

    testWidgets('ShareHelper.shareApp executes cleanly with valid context',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return ElevatedButton(
                  onPressed: () {
                    ShareHelper.shareApp(context);
                  },
                  child: const Text('مشاركة التطبيق'),
                );
              },
            ),
          ),
        ),
      );

      expect(find.text('مشاركة التطبيق'), findsOneWidget);
      await tester.tap(find.text('مشاركة التطبيق'));
      await tester.pump();
    });
  });
}
