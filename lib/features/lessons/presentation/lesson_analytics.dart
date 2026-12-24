import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/analytics/analytics_service.dart';
import '../../../shared/models/catalog/lesson_entity.dart';

/// Records that a learner reached a lesson's content. Call once per visit.
void trackLessonStarted(
  WidgetRef ref,
  LessonEntity lesson,
  Set<String> completedLessonIds,
) => unawaited(
  ref
      .read(learningAnalyticsServiceProvider)
      .track(
        LearningAnalyticsEvents.lessonStarted,
        source: 'lesson_detail',
        sourceId: lesson.id,
        metadata: {
          'categoryId': lesson.categoryId,
          'estimatedMinutes': lesson.estimatedMinutes,
          'alreadyCompleted': completedLessonIds.contains(lesson.id),
        },
      ),
);
