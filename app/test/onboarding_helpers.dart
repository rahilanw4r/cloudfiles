import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Reads the 24 words shown on `SavePhraseStep`, advances to
/// `ConfirmPhraseStep`, enters the 3 requested words, and submits.
Future<String> confirmNewVaultPhrase(
  WidgetTester tester, {
  bool uppercase = false,
  bool settle = false,
}) async {
  expect(find.byKey(const ValueKey('phrase-title')), findsOneWidget);
  final words = [
    for (var i = 0; i < 24; i++)
      tester.widget<Text>(find.byKey(ValueKey('recovery-word-$i'))).data!,
  ];
  await tester.ensureVisible(find.byKey(const ValueKey('phrase-saved-continue')));
  await tester.tap(find.byKey(const ValueKey('phrase-saved-continue')));
  await tester.pumpAndSettle();

  await fillConfirmPhraseWords(tester, words, uppercase: uppercase);
  await tester.ensureVisible(find.byKey(const ValueKey('confirm-phrase-submit')));
  await tester.tap(find.byKey(const ValueKey('confirm-phrase-submit')));
  if (settle) {
    await tester.pumpAndSettle();
  } else {
    await tester.pump();
  }
  return words.join(' ');
}

/// Fills the 3 confirmation fields matching the 1-based position in each
/// field's label (e.g. `Word 4`).
Future<void> fillConfirmPhraseWords(
  WidgetTester tester,
  List<String> words, {
  bool uppercase = false,
}) async {
  final numberRe = RegExp(r'(\d+)');
  for (var i = 0; i < 3; i++) {
    final field = find.byKey(ValueKey('confirm-word-$i'));
    final widget = tester.widget<TextField>(field);
    final label = widget.decoration?.labelText ?? '';
    final match = numberRe.firstMatch(label);
    if (match == null) {
      throw StateError('Missing word number in label "$label"');
    }
    final position = int.parse(match.group(1)!);
    final answer = uppercase
        ? words[position - 1].toUpperCase()
        : words[position - 1];
    await tester.enterText(field, answer);
  }
  FocusManager.instance.primaryFocus?.unfocus();
  await tester.pump();
}
