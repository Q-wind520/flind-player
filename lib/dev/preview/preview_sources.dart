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

import 'package:flind_player/core/models/track.dart';
import 'package:flind_player/core/services/lrc_parser.dart';
import 'package:flind_player/core/services/lyrics_provider.dart';
import 'package:flind_player/core/sources/music_source.dart';
import 'package:flind_player/core/sources/source_track_id.dart';

/// A [MusicSource] that searches the seeded preview fixtures.
///
/// It advertises only search: the preview's playback controller is simulated,
/// so [resolveStream] is deliberately unsupported. It also implements
/// [LyricsProvider] for fixtures that carry an LRC string.
class PreviewMusicSource implements MusicSource, LyricsProvider {
  PreviewMusicSource({
    required this.id,
    required List<Track> tracks,
    Map<String, String> lrcByUri = const <String, String>{},
  }) : _tracks = List<Track>.unmodifiable(tracks),
       _lrcByUri = Map<String, String>.unmodifiable(lrcByUri);

  @override
  final String id;

  final List<Track> _tracks;
  final Map<String, String> _lrcByUri;

  @override
  SourceCapabilities get capabilities =>
      const SourceCapabilities(<SourceCapability>{SourceCapability.search});

  @override
  Future<List<Track>> search(String query, {int page = 1}) async {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return const <Track>[];

    final matches = <Track>[];
    for (final track in _tracks) {
      if (track.source != id) continue;
      final haystack = <String?>[
        track.title,
        track.artist,
        track.album,
      ].whereType<String>().join('\n').toLowerCase();
      if (!haystack.contains(needle)) continue;
      matches.add(track);
      if (matches.length >= 20) break;
    }
    return List<Track>.unmodifiable(matches);
  }

  @override
  Future<Track> fetchTrack(SourceTrackId trackId) async {
    for (final track in _tracks) {
      if (track.source == id && track.sourceTrackId == trackId) return track;
    }
    throw StateError('Preview source $id has no track $trackId');
  }

  @override
  Future<StreamInfo> resolveStream(Track track) {
    throw UnsupportedError('Preview playback is simulated');
  }

  @override
  Future<Lyric?> lyricsFor(Track track) async {
    final lrc = _lrcByUri[track.uri];
    if (lrc == null) return null;
    return parseLrc(lrc);
  }
}
