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
import 'package:flind_player/core/sources/source_track_id.dart';

/// Stable demo content for the dev web preview.
///
/// Covers are same-origin URLs under `web/preview/covers/`, never local paths:
/// the browser cannot read a `File` and `Image.file` would throw.
abstract final class PreviewFixtures {
  /// 10 Bilibili, 10 NetEase and 6 local tracks, so source badges, mixed
  /// sorting and the "unavailable" rendering all have something to show.
  static final List<Track> tracks = List<Track>.unmodifiable(<Track>[
    _bili(1, '夜航星', '不才', '夜航星', const Duration(minutes: 3, seconds: 52)),
    _bili(2, '海底', '一支榴莲', '海底', const Duration(minutes: 4, seconds: 16)),
    _bili(3, '起风了', '买辣椒也用券', '起风了', const Duration(minutes: 5, seconds: 25)),
    _bili(4, '成都', '赵雷', '无法长大', const Duration(minutes: 5, seconds: 28)),
    _bili(5, '平凡之路', '朴树', '猎户星座', const Duration(minutes: 5, seconds: 2)),
    _bili(6, '光年之外', 'G.E.M. 邓紫棋', '光年之外', const Duration(minutes: 3, seconds: 55)),
    _bili(7, '句号', 'G.E.M. 邓紫棋', '启示录', const Duration(minutes: 4)),
    _bili(8, '孤勇者', '陈奕迅', '孤勇者', const Duration(minutes: 4, seconds: 16)),
    _bili(9, '这世界那么多人', '莫文蔚', '这世界那么多人', const Duration(minutes: 4, seconds: 45)),
    _bili(10, '漠河舞厅', '柳爽', '漠河舞厅', const Duration(minutes: 4, seconds: 56)),
    _netease(1, '晴天', '周杰伦', '叶惠美', const Duration(minutes: 4, seconds: 29)),
    _netease(2, '稻香', '周杰伦', '魔杰座', const Duration(minutes: 3, seconds: 43)),
    _netease(3, '七里香', '周杰伦', '七里香', const Duration(minutes: 4, seconds: 59)),
    _netease(4, '演员', '薛之谦', '绅士', const Duration(minutes: 4, seconds: 21)),
    _netease(5, '丑八怪', '薛之谦', '意外', const Duration(minutes: 4, seconds: 14)),
    _netease(6, '后来', '刘若英', '我等你', const Duration(minutes: 5, seconds: 41)),
    _netease(7, '匆匆那年', '王菲', '匆匆那年', const Duration(minutes: 4)),
    _netease(8, '小幸运', '田馥甄', '我的少女时代', const Duration(minutes: 4, seconds: 25)),
    _netease(9, '年少有为', '李荣浩', '耳朵', const Duration(minutes: 4, seconds: 39)),
    _netease(10, '模特', '李荣浩', '模特', const Duration(minutes: 5, seconds: 4)),
    _local(1, '雨巷', '林间 Demo', '雨巷', 'rain-alley.flac', const Duration(minutes: 3, seconds: 18)),
    _local(2, '夏日终曲', '林间 Demo', '夏日终曲', 'summer-finale.flac', const Duration(minutes: 4, seconds: 2)),
    _local(3, '北方', '林间 Demo', '北方', 'north.mp3', const Duration(minutes: 3, seconds: 47)),
    _local(4, '潮汐', '林间 Demo', '潮汐', 'tide.flac', const Duration(minutes: 5, seconds: 11)),
    _local(5, '夜行列车', '林间 Demo', '夜行列车', 'night-train.mp3', const Duration(minutes: 4, seconds: 33)),
    _local(6, '空房间', '林间 Demo', '空房间', 'empty-room.flac', const Duration(minutes: 3, seconds: 6)),
  ]);

  /// The three custom playlists; favourites is the built-in row created by the
  /// database migration and is not in this list.
  static const List<String> customPlaylistNames = <String>[
    '深夜循环',
    '通勤',
    '空歌单',
  ];

  /// Timed LRC used by the preview source for [tracks] first entry.
  static const String lyricsLrc = '''
[00:00.00]夜航星 - 不才
[00:12.00]我在夜航的星图上
[00:20.50]寻找你留下的微光
[00:29.00]风穿过沉默的舷窗
[00:37.50]把旧日的歌轻轻唱
[00:46.00]如果宇宙也有回响
[00:54.50]请替我说一句别来无恙
[01:03.00]夜航星 夜航星
[01:11.50]带我回到最初的地方
[01:20.00]夜航星 夜航星
[01:28.50]那里还有未熄的月光
''';

  static Track _bili(
    int index,
    String title,
    String artist,
    String album,
    Duration duration,
  ) {
    final bvid = 'BV1p4411c7m${index.toString().padLeft(2, '0')}';
    final cid = 1000 + index;
    return Track(
      source: 'bilibili',
      sourceTrackId: BiliTrackId(bvid: bvid, cid: cid),
      uri: 'bilibili:$bvid:$cid',
      title: title,
      artist: artist,
      album: album,
      albumArtist: artist,
      year: 2018 + (index % 6),
      duration: duration,
      genre: '华语流行',
      coverUrl: _coverUrl(index),
    );
  }

  static Track _netease(
    int index,
    String title,
    String artist,
    String album,
    Duration duration,
  ) {
    final songId = 1860123400 + index;
    return Track(
      source: 'netease',
      sourceTrackId: NeteaseTrackId(songId: songId),
      uri: 'netease:$songId',
      title: title,
      artist: artist,
      album: album,
      albumArtist: artist,
      year: 2015 + (index % 8),
      duration: duration,
      genre: '华语流行',
      coverUrl: _coverUrl(index + 2),
    );
  }

  static Track _local(
    int index,
    String title,
    String artist,
    String album,
    String fileName,
    Duration duration,
  ) {
    final path = '/home/demo/Music/$fileName';
    return Track(
      source: 'local',
      sourceTrackId: LocalTrackId(path),
      uri: 'local:$path',
      title: title,
      artist: artist,
      album: album,
      albumArtist: artist,
      trackNo: index,
      year: 2024,
      duration: duration,
      genre: '独立',
      coverUrl: _coverUrl(index + 4),
    );
  }

  static String _coverUrl(int index) {
    final number = ((index - 1) % 6 + 1).toString().padLeft(2, '0');
    // Absolute so the preview's cover widgets take the network branch on web;
    // `Uri.base` is the dev server origin at runtime.
    return Uri.base.resolve('preview/covers/$number.jpg').toString();
  }
}
