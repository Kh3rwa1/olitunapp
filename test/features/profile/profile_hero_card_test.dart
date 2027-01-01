import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lottie/lottie.dart';
import 'package:itun/features/profile/domain/entities/profile_avatar.dart';
import 'package:itun/features/profile/domain/entities/weekly_leaderboard_entity.dart';
import 'package:itun/features/profile/presentation/providers/profile_account_providers.dart';
import 'package:itun/features/profile/presentation/providers/weekly_leaderboard_provider.dart';
import 'package:itun/features/profile/presentation/widgets/profile_hero_card.dart';
import 'package:itun/l10n/generated/app_localizations.dart';

WeeklyLeaderboardEntity _leaderboard({int? rank = 2, int points = 75}) {
  return WeeklyLeaderboardEntity(
    rank: rank,
    points: points,
    totalParticipants: 8,
    weekStart: '2026-09-07',
    weekEnd: '2026-09-13',
    generatedAt: DateTime.utc(2026, 9, 10, 5, 30),
    breakdown: rank == null ? const {} : const {'quiz_completed': 75},
  );
}

Widget _wrap({
  String? memberSince,
  WeeklyLeaderboardEntity? leaderboard,
  bool leaderboardError = false,
  String avatarId = kInitialAvatarId,
  double? cardWidth,
}) {
  final hero = ProfileHeroCard(
    userName: 'Learner',
    avatarColors: const [Color(0xFF34C77B), Color(0xFF1B9E5A)],
    avatarId: avatarId,
    level: 'Beginner',
    levelIndex: 0,
    memberSince: memberSince,
    overallProgress: 0,
    isDark: false,
    onEditName: () {},
    onEditAvatar: () {},
  );

  return ProviderScope(
    overrides: [
      weeklyLeaderboardProvider.overrideWith((ref) async {
        if (leaderboardError) throw StateError('offline');
        return leaderboard ?? _leaderboard();
      }),
      // Hero resolves avatars against the background remote sync; keep the
      // unit under test hermetic and timer-free by failing the sync fast.
      remoteAvatarListProvider.overrideWith(
        (ref) async => throw StateError('offline'),
      ),
    ],
    child: MaterialApp(
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(
        body: SingleChildScrollView(
          child: cardWidth == null
              ? hero
              : SizedBox(width: cardWidth, child: hero),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('shows the Lottie avatar animation, never an emoji', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(avatarId: kDefaultAvatarId));
    await tester.pump();
    expect(find.byType(LottieBuilder), findsOneWidget);
    expect(find.text('👶'), findsNothing);
  });

  testWidgets('shows the name initial when no avatar is selected', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('L'), findsOneWidget);
    expect(find.byType(LottieBuilder), findsNothing);
  });

  testWidgets('transparent background keeps the initial readable', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          weeklyLeaderboardProvider.overrideWith((ref) async => _leaderboard()),
          remoteAvatarListProvider.overrideWith(
            (ref) async => throw StateError('offline'),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ProfileHeroCard(
              userName: 'Learner',
              avatarColors: const [Colors.transparent, Colors.transparent],
              avatarId: kInitialAvatarId,
              level: 'Beginner',
              levelIndex: 0,
              overallProgress: 0,
              isDark: false,
              onEditName: () {},
              onEditAvatar: () {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('L'), findsOneWidget);
    expect(tester.widget<Text>(find.text('L')).style?.color, Colors.black87);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows real weekly rank and points in the existing badge', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.text('#2 · 75 pts'), findsOneWidget);
    expect(find.byIcon(Icons.emoji_events_rounded), findsOneWidget);
    expect(find.text('Beginner'), findsNothing);
  });

  testWidgets('keeps long leaderboard text contained and enlarges on tap', (
    tester,
  ) async {
    final leaderboard = _leaderboard(rank: 123456, points: 987654321);
    final shortLabel = leaderboard.shortBadgeLabel;
    final label = leaderboard.badgeLabel;

    await tester.pumpWidget(_wrap(cardWidth: 320, leaderboard: leaderboard));
    await tester.pumpAndSettle();

    final action = find.byKey(const ValueKey('profile-leaderboard-action'));
    final chip = find.byKey(const ValueKey('profile-leaderboard-chip'));
    expect(action, findsOneWidget);
    expect(chip, findsOneWidget);
    expect(tester.takeException(), isNull);

    final collapsedSize = tester.getSize(chip);
    final collapsedLabel = tester.widget<Text>(find.text(shortLabel));
    expect(collapsedLabel.maxLines, 1);
    expect(collapsedLabel.overflow, TextOverflow.ellipsis);

    await tester.tap(action);
    await tester.pumpAndSettle();

    final expandedSize = tester.getSize(chip);
    final expandedLabel = tester.widget<Text>(find.text(label));
    expect(expandedSize.height, greaterThan(collapsedSize.height));
    expect(expandedLabel.maxLines, isNull);
    expect(expandedLabel.overflow, TextOverflow.visible);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows unranked instead of inventing a rank', (tester) async {
    await tester.pumpWidget(
      _wrap(leaderboard: _leaderboard(rank: null, points: 0)),
    );
    await tester.pumpAndSettle();
    expect(find.text('Unranked'), findsOneWidget);
    expect(find.textContaining('#'), findsNothing);
  });

  testWidgets('shows unavailable instead of stale or fake data on error', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap(leaderboardError: true));
    await tester.pumpAndSettle();
    expect(find.text('Leaderboard'), findsOneWidget);
    expect(
      find.bySemanticsLabel(RegExp('Leaderboard unavailable')),
      findsOneWidget,
    );
    expect(find.textContaining('pts'), findsNothing);
  });

  testWidgets('fits the guest name and leaderboard chip on a phone', (
    tester,
  ) async {
    await tester.pumpWidget(
      _wrap(cardWidth: 358, leaderboard: _leaderboard(rank: null, points: 0)),
    );
    await tester.pumpAndSettle();
    final name = find.text('Learner');
    final chip = find.text('Unranked');
    expect(name, findsOneWidget);
    expect(chip, findsOneWidget);
    for (final finder in [name, chip]) {
      final paragraph = tester.renderObject<RenderParagraph>(finder);
      expect(paragraph.didExceedMaxLines, isFalse);
    }
  });

  testWidgets('hides the Since line when creation date is unknown', (
    tester,
  ) async {
    await tester.pumpWidget(_wrap());
    await tester.pumpAndSettle();
    expect(find.textContaining('Since'), findsNothing);
  });

  testWidgets('shows formatted Since date when known', (tester) async {
    await tester.pumpWidget(_wrap(memberSince: '2024-04-01'));
    await tester.pumpAndSettle();
    expect(find.text('Since Apr 01, 2024'), findsOneWidget);
  });
}
