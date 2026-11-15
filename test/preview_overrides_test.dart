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
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/data/providers/database_providers.dart';
import 'package:flind_player/data/providers/online_source_providers.dart';
import 'package:flind_player/data/providers/playback_providers.dart';
import 'package:flind_player/dev/preview/preview_fixtures.dart';
import 'package:flind_player/dev/preview/preview_overrides.dart';
import 'package:flind_player/dev/preview/preview_playback_controller.dart';
import 'package:flind_player/dev/preview/preview_sources.dart';

void main() {
  test('overrides the database, playback controller and online sources', () {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);

    final playback = PreviewPlaybackController();
    final sources = <PreviewMusicSource>[
      PreviewMusicSource(id: 'bilibili', tracks: PreviewFixtures.tracks),
      PreviewMusicSource(id: 'netease', tracks: PreviewFixtures.tracks),
    ];

    final container = ProviderContainer(
      overrides: buildPreviewOverrides(
        database: db,
        playback: playback,
        sources: sources,
      ),
    );

    expect(identical(container.read(appDatabaseProvider), db), isTrue);
    expect(
      identical(container.read(playbackControllerProvider), playback),
      isTrue,
    );
    expect(
      container.read(onlineSourcesProvider).map((source) => source.id),
      <String>['bilibili', 'netease'],
    );

    container.dispose();
    expect(playback.isDisposed, isTrue);
  });
}
