import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../../../shared/providers/offline_audio_provider.dart';
import 'settings_widgets.dart';

/// Saves all lesson audio for offline use. Hidden on web, which has no
/// on-disk audio cache.
class OfflineAudioCard extends ConsumerWidget {
  const OfflineAudioCard({super.key, required this.isDark, this.index = 5});

  final bool isDark;
  final int index;

  /// Measured from the live catalogue, December 2026 (1,567 WAV clips).
  static const _approximateSize = '~135 MB';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (kIsWeb) return const SizedBox.shrink();
    final l10n = AppLocalizations.of(context)!;
    final audio = ref.watch(offlineAudioProvider);
    final progress = '${audio.saved} / ${audio.total}';

    return SettingsCard(
      title: l10n.offlineLessons,
      icon: Icons.download_rounded,
      color: AppColors.brandBlue,
      index: index,
      children: [
        SettingTile(
          icon: audio.complete
              ? Icons.download_done_rounded
              : Icons.download_for_offline_rounded,
          title: l10n.offlineLessons,
          subtitle: switch (audio) {
            OfflineAudioState(failed: true) =>
              '${l10n.voiceDownloadFailed} $progress',
            OfflineAudioState(total: > 0) => progress,
            _ => '${l10n.paywallValueOfflineSubtitle} $_approximateSize',
          },
          isDark: isDark,
          onTap: () => ref
              .read(offlineAudioProvider.notifier)
              .download(OfflineAudioPack.full),
        ),
      ],
    );
  }
}
