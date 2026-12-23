import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/audio/audio_cache_manager.dart';
import '../../core/storage/hive_service.dart';
import '../models/content_models.dart';
import 'content_providers.dart';
import 'language_settings_providers.dart';

/// Which clips to keep on the device. [starter] is small enough to fetch
/// without asking about data use; [full] is well over 100 MB of WAV audio.
enum OfflineAudioPack {
  starter([ContentKind.letter, ContentKind.number]),
  full([
    ContentKind.letter,
    ContentKind.number,
    ContentKind.word,
    ContentKind.sentence,
    ContentKind.lesson,
  ]);

  const OfflineAudioPack(this.kinds);

  final List<ContentKind> kinds;
}

class OfflineAudioState {
  const OfflineAudioState({
    this.saved = 0,
    this.total = 0,
    this.running = false,
    this.failed = false,
  });

  final int saved;
  final int total;
  final bool running;
  final bool failed;

  bool get complete => total > 0 && saved == total;
}

/// Saves lesson audio into the cache the player already reads from.
class OfflineAudioNotifier extends Notifier<OfflineAudioState> {
  static const _batchSize = 6;
  static const _starterDoneKey = 'starter_audio_download_done';

  @override
  OfflineAudioState build() => const OfflineAudioState();

  /// Honours the onboarding "download starter audio" choice, once.
  Future<void> downloadStarterIfRequested() async {
    if (!ref.read(starterAudioDownloadProvider)) return;
    final prefs = ref.read(sharedPreferencesProvider);
    if (prefs.getBool(_starterDoneKey) ?? false) return;
    if (await download(OfflineAudioPack.starter)) {
      await prefs.setBool(_starterDoneKey, true);
    }
  }

  /// Returns true only when every clip is really on the device.
  Future<bool> download(OfflineAudioPack pack) async {
    if (state.running) return false;
    state = const OfflineAudioState(running: true);
    var saved = 0;
    var total = 0;
    try {
      final urls = await _urlsFor(pack);
      total = urls.length;
      final cache = ref.read(audioCacheManagerProvider);
      for (var i = 0; i < urls.length; i += _batchSize) {
        final batch = urls.skip(i).take(_batchSize).toList();
        await cache.precache(batch);
        final hits = (await Future.wait(
          batch.map(cache.isCached),
        )).where((hit) => hit).length;
        saved += hits;
        // Nothing landed: offline or out of space. Stop instead of grinding
        // through the rest; a retry resumes from what is already saved.
        if (hits == 0) break;
        state = OfflineAudioState(saved: saved, total: total, running: true);
      }
    } catch (_) {
      // Reported to the learner through [OfflineAudioState.failed].
    }
    final complete = total > 0 && saved == total;
    state = OfflineAudioState(saved: saved, total: total, failed: !complete);
    return complete;
  }

  Future<List<String>> _urlsFor(OfflineAudioPack pack) async {
    final urls = <String>{};
    for (final kind in pack.kinds) {
      final items = await ref.read(contentListProvider((kind, null)).future);
      for (final item in items) {
        urls.add(item.effectiveAudioUrl ?? '');
        if (kind != ContentKind.lesson) continue;
        urls.addAll(item.toLessonEntity().blocks.map((b) => b.audioUrl ?? ''));
      }
    }
    return urls.where((url) => url.startsWith('http')).toList();
  }
}

final offlineAudioProvider =
    NotifierProvider<OfflineAudioNotifier, OfflineAudioState>(
      OfflineAudioNotifier.new,
    );
