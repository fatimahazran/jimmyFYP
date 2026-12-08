import 'package:flutter_test/flutter_test.dart';
import 'package:jimmy/data/ai_helper.dart';

void main() {
  group('AiHelper.canUse (once per progress)', () {
    test('never used before', () {
      expect(AiHelper.canUse(usedAtProgress: null, savedProgress: 0), isTrue);
    });

    test('already used at this progress', () {
      expect(AiHelper.canUse(usedAtProgress: 40, savedProgress: 40), isFalse);
    });

    test('progress changed since last use', () {
      expect(AiHelper.canUse(usedAtProgress: 40, savedProgress: 60), isTrue);
    });
  });

  group('AiHelper.buildPrompt', () {
    test('includes title, course, progress and requirement', () {
      final String prompt = AiHelper.buildPrompt(
        title: 'Lab Report 2',
        courseCode: 'SKP3101',
        requirement: 'Write a 1000-word report on the experiment.',
        progress: 40,
      );

      expect(prompt, contains('Assignment: Lab Report 2'));
      expect(prompt, contains('Course: SKP3101'));
      expect(prompt, contains('Current progress: 40%'));
      expect(prompt, contains('<requirement>'));
      expect(prompt, contains('Write a 1000-word report'));
      expect(prompt, isNot(contains('Days until deadline')));
    });

    test('adds days until the deadline', () {
      final DateTime now = DateTime.now();
      final String prompt = AiHelper.buildPrompt(
        title: 'Essay',
        courseCode: '',
        requirement: 'Essay brief',
        progress: 0,
        deadline: DateTime(now.year, now.month, now.day + 5),
      );

      expect(prompt, contains('Course: -'));
      expect(prompt, contains('Days until deadline: 5'));
    });

    test('cuts a very long requirement', () {
      final String prompt = AiHelper.buildPrompt(
        title: 'T',
        courseCode: 'C',
        requirement: 'a' * (AiHelper.maxRequirementLength + 500),
        progress: 0,
      );

      expect(
        'a'.allMatches(prompt).length,
        lessThanOrEqualTo(AiHelper.maxRequirementLength + 5),
      );
    });
  });

  group('AiHelper.systemInstruction (teach, not do)', () {
    test('keeps the tutor rules and all six headings', () {
      const String s = AiHelper.systemInstruction;
      expect(s, contains('You must NOT'));
      expect(s, contains('DIFFERENT topic'));
      expect(s, contains('SIMILAR question'));
      expect(s, contains("student's language"));
      expect(s, contains('they never'));
      expect(s, contains("Write the student's reflection"));
      for (final String h in [
        'What this assignment wants',
        'Checklist',
        'Ideas to get you started',
        'Example answer',
        'Your next step',
        'Think about this for your reflection',
      ]) {
        expect(s, contains(h));
      }
    });
  });

  group('AiHelper.isBusyError (switch to backup model)', () {
    test('overloaded and unavailable errors count as busy', () {
      expect(AiHelper.isBusyError(Exception('The model is overloaded.')), isTrue);
      expect(AiHelper.isBusyError(Exception('503 UNAVAILABLE')), isTrue);
    });

    test('detects an unsupported thinking level', () {
      expect(
        AiHelper.isThinkingNotSupported(Exception(
          'Thinking level MINIMAL is not supported for this model.',
        )),
        isTrue,
      );
      expect(AiHelper.isThinkingNotSupported(Exception('overloaded')), isFalse);
    });

    test('detects a model that is not available', () {
      expect(
        AiHelper.isModelUnavailable(
          Exception('models/gemini-4-hydrogen is not found for API version'),
        ),
        isTrue,
      );
      expect(AiHelper.isModelUnavailable(Exception('overloaded')), isFalse);
    });

    test('other errors do not', () {
      expect(AiHelper.isBusyError(Exception('Permission denied')), isFalse);
    });

    test('busy errors get a friendly message', () {
      expect(
        AiHelper.friendlyError(Exception('The model is overloaded.')).message,
        contains('busy'),
      );
    });
  });

  group('AiHelper.detectLanguage', () {
    test('Malay brief, with typos and short forms', () {
      expect(
        AiHelper.detectLanguage(
          'buat laporan psl data jualan kedai, x lebih 1000 perkataan. '
          'guna graf dan terangkan dapatan dgn jelas',
        ),
        'Malay',
      );
    });

    test('English brief', () {
      expect(
        AiHelper.detectLanguage(
          'Write a 1000-word report on the sales data. Use graphs and '
          'explain your findings clearly.',
        ),
        'Other',
      );
    });

    test('Malay prompt asks for a Malay reply', () {
      final String prompt = AiHelper.buildPrompt(
        title: 'Laporan',
        courseCode: 'BBM3101',
        requirement: 'Sila sediakan laporan kumpulan tentang kajian ini '
            'dan hantar sebelum tarikh akhir.',
        progress: 10,
      );
      expect(prompt, contains('REPLY LANGUAGE: Malay'));
    });
  });

  group('AiHelper.cleanReply', () {
    test('removes markdown and keeps bullets', () {
      const String reply = '## Checklist\n**Bold** text\n- first\n* second';
      expect(
        AiHelper.cleanReply(reply),
        'Checklist\nBold text\n• first\n• second',
      );
    });
  });
}
