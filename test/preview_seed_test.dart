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

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flind_player/core/models/download_task.dart';
import 'package:flind_player/core/repositories/playlist_repository.dart';
import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/data/repositories/drift_download_repository.dart';
import 'package:flind_player/data/repositories/drift_favorites_repository.dart';
import 'package:flind_player/data/repositories/drift_music_library_repository.dart';
import 'package:flind_player/data/repositories/drift_playback_stats_repository.dart';
import 'package:flind_player/data/repositories/drift_playlist_repository.dart';
import 'package:flind_player/dev/preview/preview_seed.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() => db.close());

  test('seeds a representative preview library exactly once', () async {
    final fixedNow = DateTime(2026, 11, 16, 12);
    await seedPreviewData(db, now: fixedNow);

    final library = DriftMusicLibraryRepository(db);
    final tracks = await library.allTracks();
    expect(tracks, hasLength(26));
    expect(tracks.where((track) => track.source == 'bilibili'), hasLength(10));
    expect(tracks.where((track) => track.source == 'netease'), hasLength(10));
    expect(tracks.where((track) => track.source == 'local'), hasLength(6));
    expect(tracks.every((track) => track.coverPath == null), isTrue);
    expect(tracks.every((track) => track.coverUrl != null), isTrue);

    final favorites = await DriftFavoritesRepository(db).allFavorites();
    expect(favorites, hasLength(8));

    final playlists = DriftPlaylistRepository(db);
    final allPlaylists = await playlists.watchPlaylists().first;
    final custom = allPlaylists
        .where((playlist) => playlist.kind == PlaylistKind.custom)
        .toList(growable: false);
    expect(custom, hasLength(3));
    expect(
      custom.map((playlist) => playlist.name),
      containsAll(<String>['深夜循环', '通勤', '空歌单']),
    );
    final byName = <String, Playlist>{
      for (final playlist in custom) playlist.name: playlist,
    };
    expect(
      await playlists.playlistTracks(byName['深夜循环']!.id),
      hasLength(12),
    );
    expect(await playlists.playlistTracks(byName['通勤']!.id), hasLength(6));
    expect(await playlists.playlistTracks(byName['空歌单']!.id), isEmpty);

    final stats = DriftPlaybackStatsRepository(db);
    final recent = await stats.recent(limit: 100);
    expect(recent, hasLength(35));
    expect(recent.where((event) => event.countsAsPlay), hasLength(29));

    final tasks = await DriftDownloadRepository(db).watchTasks().first;
    expect(tasks, hasLength(6));
    expect(
      tasks.map((task) => task.status).toSet(),
      containsAll(DownloadStatus.values),
    );

    final cacheRows = await db.select(db.audioCache).get();
    expect(cacheRows, hasLength(8));
    expect(cacheRows.where((row) => row.pinned), hasLength(5));
    expect(cacheRows.every((row) => row.coverPath == null), isTrue);

    await seedPreviewData(db, now: fixedNow);
    expect(await library.allTracks(), hasLength(26));
    expect(await DriftFavoritesRepository(db).allFavorites(), hasLength(8));
    expect(await playlists.watchPlaylists().first, hasLength(4));
    expect(await stats.recent(limit: 100), hasLength(35));
    expect(await DriftDownloadRepository(db).watchTasks().first, hasLength(6));
    expect(await db.select(db.audioCache).get(), hasLength(8));
  });
}
