import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/features/profile/presentation/widgets/offline_audio_card.dart';
import 'package:itun/features/profile/presentation/widgets/settings_widgets.dart';
import 'package:itun/l10n/generated/app_localizations.dart';
import 'package:itun/shared/providers/offline_audio_provider.dart';

class _FakeOfflineAudio extends OfflineAudioNotifier {
  @override
  Future<bool> download(OfflineAudioPack pack) async {
    expect(pack, OfflineAudioPack.full);
    state = const OfflineAudioState(saved: 3, total: 9, failed: true);
    return false;
  }
}

void main() {
  testWidgets('shows the size first, then an honest failure count', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [offlineAudioProvider.overrideWith(_FakeOfflineAudio.new)],
        child: const MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: OfflineAudioCard(isDark: false)),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('135 MB'), findsOneWidget);

    await tester.tap(find.byType(SettingTile));
    await tester.pumpAndSettle();
    expect(find.textContaining('3 / 9'), findsOneWidget);
  });
}
