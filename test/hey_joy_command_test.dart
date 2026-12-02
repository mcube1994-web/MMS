import 'package:flutter_test/flutter_test.dart';
import 'package:mms/features/assistant/hey_joy_button.dart';

void main() {
  group('commandAfterHeyJoy', () {
    test('keeps a command spoken after the wake phrase', () {
      expect(commandAfterHeyJoy('Hey Joy, play'), 'play');
      expect(commandAfterHeyJoy('HEY JOY pause'), 'pause');
      expect(commandAfterHeyJoy('Hey Joy, download Mahabharata'), 'download mahabharata');
    });

    test('returns an empty command for the wake phrase alone', () {
      expect(commandAfterHeyJoy('Hey Joy'), '');
      expect(commandAfterHeyJoy('Hey Joy!'), '');
    });

    test('returns null when the wake phrase is absent', () {
      expect(commandAfterHeyJoy('play music'), isNull);
    });
  });
}
