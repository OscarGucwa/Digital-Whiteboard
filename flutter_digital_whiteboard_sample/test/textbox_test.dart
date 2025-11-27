import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import '../lib/movable_textbox.dart';

void main() {
  testWidgets('MovableTextBox updates displayed text when rebuilt', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              MovableTextBox(
                text: 'Hello',
                position: const Offset(0, 0),
                size: const Size(200, 60),
                onChanged: (_) {},
                onPositionChanged: (_) {},
                onDelete: () {},
                onResize: (_) {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Hello'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              MovableTextBox(
                text: 'Updated',
                position: const Offset(0, 0),
                size: const Size(200, 60),
                onChanged: (_) {},
                onPositionChanged: (_) {},
                onDelete: () {},
                onResize: (_) {},
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('Updated'), findsOneWidget);
  });
}
