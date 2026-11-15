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

import 'package:flutter_riverpod/misc.dart';

import 'package:flind_player/core/sources/online_source.dart';
import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/data/providers/database_providers.dart';
import 'package:flind_player/data/providers/online_source_providers.dart';
import 'package:flind_player/data/providers/playback_providers.dart';
import 'package:flind_player/dev/preview/preview_playback_controller.dart';
import 'package:flind_player/dev/preview/preview_sources.dart';

/// The production providers the browser cannot run, replaced for the preview.
///
/// Everything else keeps its real wiring: settings, playlists, favourites,
/// statistics and downloads all read the injected [database]. The production
/// online-source cards deliberately keep their real providers so they show
/// their normal empty/error states.
List<Override> buildPreviewOverrides({
  required AppDatabase database,
  required PreviewPlaybackController playback,
  required List<PreviewMusicSource> sources,
}) {
  return <Override>[
    appDatabaseProvider.overrideWithValue(database),
    playbackControllerProvider.overrideWith((ref) {
      ref.onDispose(playback.dispose);
      return playback;
    }),
    onlineSourcesProvider.overrideWithValue(<SourceDescriptor>[
      for (final source in sources)
        SourceDescriptor(id: source.id, source: source),
    ]),
  ];
}
