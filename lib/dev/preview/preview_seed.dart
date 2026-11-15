// Flind Player - cross-platform music player
// Copyright (C) 2026 top.qwind.app
//
// This program is free software: you can redistribute it and/or modify
// it under the terms of the GNU General Public License as published by
// the Free Software Foundation, version 3 of the License.
//
// This program is distributed in the hope that it will be useful,
// but WITHOUT ANY WARRANTY; without even the implied warranty of
// MERCHANTABILITY or FITNESS FOR A PARTICULAR PURPOSE.  See the
// GNU General Public License for more details.
//
// You should have received a copy of the GNU General Public License
// along with this program.  If not, see <https://www.gnu.org/licenses/>.

import 'package:drift/drift.dart';

import 'package:flind_player/core/models/download_task.dart';
import 'package:flind_player/core/models/playback_session.dart';
import 'package:flind_player/data/codec/source_track_id_codec.dart';
import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/data/repositories/drift_download_repository.dart';
import 'package:flind_player/data/repositories/drift_favorites_repository.dart';
import 'package:flind_player/data/repositories/drift_music_library_repository.dart';
import 'package:flind_player/data/repositories/drift_playback_stats_repository.dart';
import 'package:flind_player/data/repositories/drift_playlist_repository.dart';
import 'package:flind_player/dev/preview/preview_fixtures.dart';

/// Populates [db] with the preview's demo library.
///
/// Idempotent: once the pool has any track the seed is skipped, so a reload
/// keeps the state the user left behind. [now] anchors the relative dates so
/// tests are deterministic.
Future<void> seedPreviewData(AppDatabase db, {DateTime? now}) async {
  final existing = await db.select(db.tracks).get();
  if (existing.isNotEmpty) return;

  final clock = now ?? DateTime.now();
  final library = DriftMusicLibraryRepository(db);
  final playlists = DriftPlaylistRepository(db, library: library);
  final favorites = DriftFavoritesRepository(db);
  final stats = DriftPlaybackStatsRepository(db, clock: () => clock);
  final downloads = DriftDownloadRepository(db, clock: () => clock);

  await db.transaction(() async {
    await library.upsertTracks(PreviewFixtures.tracks);

    for (final track in PreviewFixtures.tracks.take(8)) {
      await favorites.addFavorite(track);
    }

    final lateNight = await playlists.createPlaylist(
      name: PreviewFixtures.customPlaylistNames[0],
      description: '凌晨两点的循环列表',
    );
    for (final track in PreviewFixtures.tracks.skip(4).take(12)) {
      await playlists.addTrack(lateNight.id, track);
    }

    final commute = await playlists.createPlaylist(
      name: PreviewFixtures.customPlaylistNames[1],
      description: '地铁上的四十分钟',
    );
    for (final track in PreviewFixtures.tracks.skip(12).take(6)) {
      await playlists.addTrack(commute.id, track);
    }

    await playlists.createPlaylist(
      name: PreviewFixtures.customPlaylistNames[2],
      description: '还没有想好放什么',
    );

    for (var i = 0; i < 35; i++) {
      final track = PreviewFixtures.tracks[i % PreviewFixtures.tracks.length];
      final short = i % 5 == 0;
      final completed = i % 7 == 0;
      final startedAt = clock.subtract(
        Duration(days: (i * 3) % 28, minutes: i * 17),
      );
      final listened = short
          ? const Duration(seconds: 12)
          : Duration(seconds: 130 + (i % 4) * 30);
      await stats.record(
        PlaybackSession(
          trackUri: track.uri,
          startedAt: startedAt,
          endedAt: startedAt.add(listened),
          listened: listened,
          completed: completed,
          position: completed ? track.duration : listened,
          duration: track.duration,
        ),
      );
    }

    const downloadSpecs = <
      ({
        DownloadStatus status,
        int done,
        int total,
        String? error,
      })
    >[
      (status: DownloadStatus.queued, done: 0, total: 8_400_000, error: null),
      (
        status: DownloadStatus.downloading,
        done: 3_200_000,
        total: 8_400_000,
        error: null,
      ),
      (
        status: DownloadStatus.paused,
        done: 1_100_000,
        total: 6_700_000,
        error: null,
      ),
      (status: DownloadStatus.done, done: 7_900_000, total: 7_900_000, error: null),
      (
        status: DownloadStatus.failed,
        done: 420_000,
        total: 7_500_000,
        error: '网络中断，请重试',
      ),
      (status: DownloadStatus.canceled, done: 0, total: 5_200_000, error: null),
    ];

    for (var i = 0; i < downloadSpecs.length; i++) {
      final spec = downloadSpecs[i];
      final track =
          PreviewFixtures.tracks[10 + i % PreviewFixtures.tracks.length];
      await downloads.record(
        DownloadTaskUpdate(
          trackUri: track.uri,
          status: spec.status,
          qualityId: '30280',
          filePath: spec.status == DownloadStatus.done
              ? '/preview/audio/download-$i.mp3'
              : null,
          bytesDone: spec.done,
          bytesTotal: spec.total,
          error: spec.error,
          completedAt: spec.status == DownloadStatus.done
              ? clock.subtract(const Duration(days: 2))
              : null,
        ),
      );
    }

    for (var i = 0; i < 8; i++) {
      final track = PreviewFixtures.tracks[i];
      await db
          .into(db.audioCache)
          .insert(
            AudioCacheCompanion.insert(
              source: track.source,
              sourceTrackId: encodeSourceTrackId(track.sourceTrackId),
              trackUri: Value(track.uri),
              filePath: '/preview/audio/cache-$i.mp3',
              bytes: 3_500_000 + i * 310_000,
              qualityId: '30280',
              pinned: Value(i < 5),
              cachedAt: clock
                  .subtract(Duration(days: 12 - i))
                  .millisecondsSinceEpoch,
              lastAccessedAt: clock
                  .subtract(Duration(days: 4 - i % 4))
                  .millisecondsSinceEpoch,
            ),
          );
    }
  });
}
