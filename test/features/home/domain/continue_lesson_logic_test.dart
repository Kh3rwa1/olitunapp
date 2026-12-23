import 'package:flutter_test/flutter_test.dart';
import 'package:itun/features/home/domain/continue_lesson_logic.dart';
import 'package:itun/shared/models/catalog/category_entity.dart';
import 'package:itun/shared/models/catalog/lesson_entity.dart';

void main() {
  LessonEntity lesson(String id, String categoryId) => LessonEntity(
    id: id,
    categoryId: categoryId,
    titleOlChiki: id,
    titleLatin: id,
  );
  const category = CategoryEntity(
    id: 'real',
    titleOlChiki: 'real',
    titleLatin: 'real',
  );
  final lessons = [lesson('ttt', 'deleted_category'), lesson('l1', 'real')];

  test('offers the real lesson before any orphan', () {
    final next = continueLessonFor(
      lessons: lessons,
      completedLessonIds: const {},
      categories: const [category],
    );
    expect(next?.id, 'l1');
  });

  test('a finished learner is never sent to an orphaned lesson', () {
    final next = continueLessonFor(
      lessons: lessons,
      completedLessonIds: const {'l1'},
      categories: const [category],
    );
    expect(next, isNull);
  });
}
