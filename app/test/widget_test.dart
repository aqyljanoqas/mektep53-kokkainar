import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mektep53/logic/models.dart';
import 'package:mektep53/ui/theme.dart';

void main() {
  testWidgets('ауысым ауыстырғыш таңдауды хабарлайды', (tester) async {
    String? picked;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: ShiftSwitch(keys: const ['1', '2'], value: '1', onChanged: (k) => picked = k),
      ),
    ));
    expect(find.text('1-ауысым'), findsOneWidget);
    await tester.tap(find.text('2-ауысым'));
    expect(picked, '2');
  });

  test('сағат форматы', () {
    expect(hm(7 * 60 + 5), '07:05');
  });
}
