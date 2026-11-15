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

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:flind_player/core/models/playback_queue.dart';
import 'package:flind_player/core/models/playback_state.dart';
import 'package:flind_player/core/models/repeat_mode.dart';
import 'package:flind_player/core/models/track.dart';
import 'package:flind_player/core/sources/source_track_id.dart';
import 'package:flind_player/dev/preview/preview_playback_controller.dart';

void main() {
  Track track(int index, Duration duration) {
    final id = NeteaseTrackId(songId: 1000 + index);
    return Track(
      source: 'netease',
      sourceTrackId: id,
      uri: 'netease:${id.songId}',
      title: 'Track $index',
      duration: duration,
    );
  }

  PlaybackQueue queueOf(List<Track> tracks, {int index = 0}) => PlaybackQueue(
    tracks: tracks,
    currentIndex: index,
    originalOrder: List<int>.generate(tracks.length, (i) => i),
  );

  test('playQueue starts the clock and pause stops it', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController(
        tickInterval: const Duration(milliseconds: 250),
      );
      final first = track(0, const Duration(seconds: 10));

      controller.playQueue(queueOf([first]), autoPlay: true);
      async.flushMicrotasks();
      expect(controller.currentState.isPlaying, isTrue);
      expect(controller.currentState.currentTrack, first);

      async.elapse(const Duration(seconds: 1));
      expect(
        controller.currentState.position.inMilliseconds,
        closeTo(1000, 260),
      );

      controller.pause();
      async.flushMicrotasks();
      final pausedAt = controller.currentState.position;
      async.elapse(const Duration(seconds: 1));
      expect(controller.currentState.position, pausedAt);
      expect(controller.currentState.isPlaying, isFalse);

      controller.dispose();
    });
  });

  test('playQueue with autoPlay false loads paused', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      final first = track(0, const Duration(seconds: 10));

      controller.playQueue(queueOf([first]), autoPlay: false);
      async.flushMicrotasks();
      expect(controller.currentState.currentTrack, first);
      expect(controller.currentState.isPlaying, isFalse);
      expect(controller.currentState.position, Duration.zero);

      controller.dispose();
    });
  });

  test('seek clamps to the track duration', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      controller.playQueue(
        queueOf([track(0, const Duration(seconds: 10))]),
        autoPlay: false,
      );
      async.flushMicrotasks();

      controller.seek(const Duration(seconds: 99));
      async.flushMicrotasks();
      expect(controller.currentState.position, const Duration(seconds: 10));

      controller.seek(const Duration(seconds: -5));
      async.flushMicrotasks();
      expect(controller.currentState.position, Duration.zero);

      controller.dispose();
    });
  });

  test('the last track completes and stops with repeat off', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController(
        tickInterval: const Duration(milliseconds: 250),
      );
      final first = track(0, const Duration(seconds: 1));
      final second = track(1, const Duration(seconds: 1));

      controller.playQueue(queueOf([first, second], index: 1), index: 1);
      async.flushMicrotasks();
      async.elapse(const Duration(seconds: 2));

      expect(controller.currentState.isPlaying, isFalse);
      expect(controller.currentState.isCompleted, isTrue);
      expect(controller.currentState.position, const Duration(seconds: 1));
      expect(controller.currentState.currentTrack, second);

      controller.dispose();
    });
  });

  test('repeat all wraps to the first track', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController(
        tickInterval: const Duration(milliseconds: 250),
      );
      final first = track(0, const Duration(seconds: 1));
      final second = track(1, const Duration(seconds: 1));

      controller.setRepeatMode(RepeatMode.all);
      controller.playQueue(queueOf([first, second], index: 1), index: 1);
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 1500));

      expect(controller.currentState.currentTrack, first);
      expect(controller.currentState.isPlaying, isTrue);
      expect(controller.currentState.isCompleted, isFalse);

      controller.dispose();
    });
  });

  test('repeat one restarts the same track', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController(
        tickInterval: const Duration(milliseconds: 250),
      );
      final first = track(0, const Duration(seconds: 1));

      controller.setRepeatMode(RepeatMode.one);
      controller.playQueue(queueOf([first]));
      async.flushMicrotasks();
      async.elapse(const Duration(milliseconds: 1500));

      expect(controller.currentState.currentTrack, first);
      expect(controller.currentState.isPlaying, isTrue);
      expect(
        controller.currentState.position.inMilliseconds,
        closeTo(500, 260),
      );

      controller.dispose();
    });
  });

  test('next and previous follow the queue', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      final first = track(0, const Duration(seconds: 10));
      final second = track(1, const Duration(seconds: 10));

      controller.playQueue(queueOf([first, second]), autoPlay: false);
      async.flushMicrotasks();

      controller.next();
      async.flushMicrotasks();
      expect(controller.currentState.currentTrack, second);
      expect(controller.currentState.position, Duration.zero);

      controller.previous();
      async.flushMicrotasks();
      expect(controller.currentState.currentTrack, first);

      controller.dispose();
    });
  });

  test('shuffle keeps the current track and unshuffle restores it', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      final tracks = List<Track>.generate(
        5,
        (i) => track(i, const Duration(seconds: 10)),
      );
      final current = tracks[2];

      controller.playQueue(queueOf(tracks, index: 2), index: 2, autoPlay: false);
      async.flushMicrotasks();

      controller.setShuffle(true);
      async.flushMicrotasks();
      expect(controller.currentState.shuffleEnabled, isTrue);
      expect(controller.currentState.currentTrack, current);

      controller.setShuffle(false);
      async.flushMicrotasks();
      expect(controller.currentState.shuffleEnabled, isFalse);
      expect(controller.currentState.currentTrack, current);

      controller.dispose();
    });
  });

  test('volume and speed clamp to the supported range', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      controller.playQueue(
        queueOf([track(0, const Duration(seconds: 10))]),
        autoPlay: false,
      );
      async.flushMicrotasks();

      controller.setVolume(9);
      controller.setSpeed(9);
      async.flushMicrotasks();
      expect(controller.currentState.volume, 1.4);
      expect(controller.currentState.speed, 2.0);

      controller.setVolume(0);
      controller.setSpeed(0);
      async.flushMicrotasks();
      expect(controller.currentState.volume, 0.01);
      expect(controller.currentState.speed, 0.5);

      controller.dispose();
    });
  });

  test('a listener that subscribes late still sees the loaded queue', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController();
      final first = track(0, const Duration(seconds: 10));

      controller.playQueue(queueOf([first]), autoPlay: false);
      async.flushMicrotasks();

      PlaybackState? received;
      unawaited(controller.state.first.then((state) => received = state));
      async.flushMicrotasks();

      expect(received?.currentTrack, first);
      expect(received?.isPlaying, isFalse);

      controller.dispose();
    });
  });

  test('dispose marks the controller disposed and stops the timer', () {
    fakeAsync((async) {
      final controller = PreviewPlaybackController(
        tickInterval: const Duration(milliseconds: 250),
      );
      controller.playQueue(
        queueOf([track(0, const Duration(seconds: 10))]),
        autoPlay: true,
      );
      async.flushMicrotasks();

      controller.dispose();
      expect(controller.isDisposed, isTrue);
      async.elapse(const Duration(seconds: 2));
      expect(controller.currentState.position, Duration.zero);
    });
  });
}
