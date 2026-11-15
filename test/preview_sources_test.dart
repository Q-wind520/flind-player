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

import 'package:flutter_test/flutter_test.dart';

import 'package:flind_player/core/sources/music_source.dart';
import 'package:flind_player/dev/preview/preview_fixtures.dart';
import 'package:flind_player/dev/preview/preview_sources.dart';

void main() {
  PreviewMusicSource source(String id) => PreviewMusicSource(
    id: id,
    tracks: PreviewFixtures.tracks,
    lrcByUri: <String, String>{
      PreviewFixtures.tracks.first.uri: PreviewFixtures.lyricsLrc,
    },
  );

  test('search matches title, artist and album within the source', () async {
    final bilibili = source('bilibili');

    final byTitle = await bilibili.search('夜');
    expect(byTitle, isNotEmpty);
    expect(byTitle.every((track) => track.source == 'bilibili'), isTrue);
    expect(byTitle.map((track) => track.title), contains('夜航星'));

    final byArtist = await source('netease').search('周杰伦');
    expect(byArtist, hasLength(3));
    expect(byArtist.every((track) => track.source == 'netease'), isTrue);

    expect(await bilibili.search('   '), isEmpty);
    expect(await bilibili.search('no such song'), isEmpty);
  });

  test('search is case-insensitive for ASCII text', () async {
    final bilibili = source('bilibili');

    final lower = await bilibili.search('g.e.m.');
    final upper = await bilibili.search('G.E.M.');

    expect(lower, hasLength(2));
    expect(upper.map((track) => track.uri), lower.map((track) => track.uri));
  });

  test('fetchTrack finds the source-specific identity', () async {
    final netease = source('netease');
    final expected = PreviewFixtures.tracks.firstWhere(
      (track) => track.source == 'netease',
    );

    final fetched = await netease.fetchTrack(expected.sourceTrackId);
    expect(fetched.uri, expected.uri);
  });

  test('resolveStream refuses to pretend it can play', () async {
    final bilibili = source('bilibili');

    expect(
      () => bilibili.resolveStream(PreviewFixtures.tracks.first),
      throwsA(isA<UnsupportedError>()),
    );
  });

  test('lyrics are returned only for tracks with fixture LRC', () async {
    final bilibili = source('bilibili');

    final lyric = await bilibili.lyricsFor(PreviewFixtures.tracks.first);
    expect(lyric, isNotNull);
    expect(lyric!.lines, isNotEmpty);
    expect(lyric.lines.first.text, contains('夜航星'));

    final missing = await bilibili.lyricsFor(PreviewFixtures.tracks[1]);
    expect(missing, isNull);
  });

  test('only search is advertised as a capability', () {
    final bilibili = source('bilibili');

    expect(bilibili.capabilities.supports(SourceCapability.search), isTrue);
    expect(bilibili.capabilities.supports(SourceCapability.login), isFalse);
  });
}
