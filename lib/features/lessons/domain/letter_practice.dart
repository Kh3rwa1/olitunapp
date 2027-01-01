import '../../../shared/models/catalog/lesson_entity.dart';

/// Adds a "trace it, then recognise it" page after every letter of the vowels
/// lesson. Derived on the device: lesson content never contains these pages.
abstract final class LetterPractice {
  static const blockType = 'letter_practice';

  static const _vowels = {'ᱚ', 'ᱟ', 'ᱤ', 'ᱩ', 'ᱮ', 'ᱳ'};

  // "ᱚ" or "ᱚ - ᱚᱞ", never a sentence that merely starts with a letter.
  static final _letterText = RegExp(
    r'^([\u1C5A-\u1C77])(?:\s*$|\s*[-–—:=]\s*\S)',
  );

  /// The single letter [block] teaches, or null.
  static String? letterOf(LessonBlockEntity block) => block.type == 'text'
      ? _letterText.firstMatch(block.textOlChiki?.trim() ?? '')?.group(1)
      : null;

  /// [blocks] with practice pages, or unchanged when this is not a lesson
  /// about the vowels. An introduction moves behind the letters, so the
  /// lesson opens with a letter instead of a paragraph.
  static List<LessonBlockEntity> addTo(List<LessonBlockEntity> blocks) {
    final letters = blocks.map(letterOf).nonNulls.toSet().toList();
    if (letters.length < 3 || !_vowels.containsAll(letters)) return blocks;

    final intro = blocks.takeWhile((b) => letterOf(b) == null).toList();
    final last = blocks.lastIndexWhere((b) => letterOf(b) != null);
    return [
      for (var i = intro.length; i < blocks.length; i++) ...[
        blocks[i],
        if (letterOf(blocks[i]) case final letter?)
          LessonBlockEntity(
            type: blockType,
            textOlChiki: letter,
            audioUrl: blocks[i].audioUrl,
            data: {'options': _options(letter, letters)},
          ),
        if (i == last) ...intro,
      ],
    ];
  }

  /// The letter and two others, preferring the ones learned just before it.
  static List<String> _options(String letter, List<String> letters) {
    final at = letters.indexOf(letter);
    return [
      letter,
      ...[
        ...letters.take(at).toList().reversed,
        ...letters.skip(at + 1),
      ].take(2),
    ];
  }

  /// Where a learner who already practised [letter] continues.
  static int pageAfter(String letter, List<LessonBlockEntity> pages) =>
      pages.indexWhere((b) => b.type == blockType && b.textOlChiki == letter) +
      1;
}
