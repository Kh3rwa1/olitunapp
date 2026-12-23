import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:itun/core/audio/audio_cache_manager.dart';
import 'package:itun/core/storage/hive_service.dart';
import 'package:itun/shared/models/content_models.dart';
import 'package:itun/shared/providers/content_providers.dart';
import 'package:itun/shared/providers/language_settings_providers.dart';
import 'package:itun/shared/providers/offline_audio_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeCache implements AudioCacheManager {
  bool online = true;
  int requests = 0;
  final saved = <String>{};

  @override
  Future<void> precache(Iterable<String> urls) async {
    requests++;
    if (online) saved.addAll(urls);
  }

  @override
  Future<bool> isCached(String url) async => saved.contains(url);

  @override
  Future<Uri> getPlayableUri(String url) async => Uri.parse(url);

  @override
  Future<void> clearCache() async => saved.clear();
}

void main() {
  late _FakeCache cache;

  Future<ProviderContainer> container({bool starter = false}) async {
    SharedPreferences.setMockInitialValues({starterAudioDownloadKey: starter});
    final prefs = await SharedPreferences.getInstance();
    cache = _FakeCache();
    final c = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        audioCacheManagerProvider.overrideWithValue(cache),
        contentListProvider.overrideWith(
          (ref, arg) async => [
            for (var i = 0; i < 10; i++)
              ContentItem(
                id: '${arg.$1.name}_$i',
                kind: arg.$1,
                categoryId: 'c',
                title: '$i',
                blocks: const [],
                updatedAt: DateTime(2026),
                audioUrl: 'https://example.com/${arg.$1.name}_$i.wav',
              ),
          ],
        ),
      ],
    );
    addTearDown(c.dispose);
    return c;
  }

  test('saves every clip and reports completion', () async {
    final c = await container();
    final ok = await c
        .read(offlineAudioProvider.notifier)
        .download(OfflineAudioPack.full);
    expect(ok, isTrue);
    expect(c.read(offlineAudioProvider).complete, isTrue);
    expect(cache.saved, hasLength(50));
  });

  test('offline stops at once, reports failure, and can be retried', () async {
    final c = await container();
    final notifier = c.read(offlineAudioProvider.notifier);
    cache.online = false;
    expect(await notifier.download(OfflineAudioPack.full), isFalse);
    expect(cache.requests, 1);
    expect(c.read(offlineAudioProvider).failed, isTrue);

    cache.online = true;
    expect(await notifier.download(OfflineAudioPack.full), isTrue);
  });

  test('onboarding choice downloads letters and numbers only, once', () async {
    final c = await container(starter: true);
    final notifier = c.read(offlineAudioProvider.notifier);
    await notifier.downloadStarterIfRequested();
    expect(cache.saved, hasLength(20));
    final before = cache.requests;
    await notifier.downloadStarterIfRequested();
    expect(cache.requests, before);
  });

  test('nothing downloads when the learner did not ask', () async {
    final c = await container();
    await c.read(offlineAudioProvider.notifier).downloadStarterIfRequested();
    expect(cache.requests, 0);
  });
}
