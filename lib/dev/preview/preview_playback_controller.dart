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
import 'dart:math';

import 'package:flind_player/core/models/playback_queue.dart';
import 'package:flind_player/core/models/playback_state.dart';
import 'package:flind_player/core/models/repeat_mode.dart';
import 'package:flind_player/core/services/playback_controller.dart';

/// A [PlaybackController] that simulates playback with a timer.
///
/// The dev web preview has no audio assets and no native engine, but the player
/// UI still needs a queue, a moving position, seeking and track transitions.
/// This implementation advances the position at real time (times [speed]),
/// stops at the queue end with repeat off, and restarts or wraps per
/// [RepeatMode].
class PreviewPlaybackController implements PlaybackController {
  /// Creates a controller.
  ///
  /// [tickInterval] is both the timer period and the amount of media time
  /// advanced per tick at 1× speed.
  PreviewPlaybackController({
    this.tickInterval = const Duration(milliseconds: 250),
  });

  /// Both the timer period and the media time advanced per tick at 1×.
  final Duration tickInterval;

  final StreamController<PlaybackState> _states =
      StreamController<PlaybackState>.broadcast();

  PlaybackQueue _queue = PlaybackQueue.empty;
  PlaybackState _state = PlaybackState.idle;
  Timer? _timer;

  bool _isPlaying = false;
  bool _isCompleted = false;
  Duration _position = Duration.zero;
  Duration? _duration;
  RepeatMode _repeat = RepeatMode.off;
  bool _shuffle = false;
  double _volume = 1.0;
  double _speed = 1.0;
  bool _disposed = false;

  @override
  Stream<PlaybackState> get state async* {
    // Replay the current state to late subscribers. The production controller
    // is driven by user actions after the UI listens; the preview preloads its
    // queue before the first frame, so a plain broadcast stream would leave the
    // mini player empty until the next transport call.
    yield _state;
    yield* _states.stream;
  }

  @override
  PlaybackState get currentState => _state;

  @override
  PlaybackQueue get queue => _queue;

  /// Whether [dispose] has run. Exposed for the preview's teardown checks.
  bool get isDisposed => _disposed;

  @override
  Future<void> playQueue(
    PlaybackQueue queue, {
    int index = 0,
    bool autoPlay = true,
  }) async {
    if (_disposed) return;

    if (queue.isEmpty) {
      _cancelTimer();
      _queue = PlaybackQueue.empty;
      _duration = null;
      _position = Duration.zero;
      _isPlaying = false;
      _isCompleted = false;
      _emit();
      return;
    }

    final clamped = index.clamp(0, queue.length - 1);
    var next = queue.copyWith(currentIndex: clamped);
    if (_shuffle) next = next.shuffled(Random());

    _queue = next;
    _duration = next.currentTrack?.duration;
    _position = Duration.zero;
    _isCompleted = false;
    _isPlaying = autoPlay;
    _emit();
    _startTimerIfPlaying();
  }

  @override
  Future<void> updateTrackCover(
    String uri, {
    String? coverPath,
    String? coverUrl,
  }) async {
    if (_disposed) return;
    final index = _queue.tracks.indexWhere((track) => track.uri == uri);
    if (index < 0) return;

    final tracks = List.of(_queue.tracks);
    tracks[index] = tracks[index].copyWith(
      coverPath: coverPath,
      coverUrl: coverUrl,
    );
    _queue = _queue.copyWith(tracks: tracks);
    _emit();
  }

  @override
  Future<void> play() async {
    if (_disposed || _queue.currentTrack == null) return;
    final duration = _duration;
    if (duration != null && _position >= duration) {
      _position = Duration.zero;
    }
    _isCompleted = false;
    _isPlaying = true;
    _emit();
    _startTimerIfPlaying();
  }

  @override
  Future<void> pause() async {
    if (_disposed) return;
    _cancelTimer();
    _isPlaying = false;
    _emit();
  }

  @override
  Future<void> togglePlayPause() async {
    if (_isPlaying) {
      await pause();
    } else {
      await play();
    }
  }

  @override
  Future<void> next() async {
    if (_disposed) return;
    final target = _queue.nextIndex(repeatMode: _repeat);
    if (target == null) return;
    _moveTo(target);
  }

  @override
  Future<void> previous() async {
    if (_disposed) return;
    final target = _queue.previousIndex(repeatMode: _repeat);
    if (target == null) return;
    _moveTo(target);
  }

  @override
  Future<void> seek(Duration position) async {
    if (_disposed) return;
    final duration = _duration;
    if (position < Duration.zero) {
      _position = Duration.zero;
    } else if (duration != null && position > duration) {
      _position = duration;
    } else {
      _position = position;
    }
    _emit();
  }

  @override
  Future<void> setRepeatMode(RepeatMode mode) async {
    if (_disposed) return;
    _repeat = mode;
    _emit();
  }

  @override
  Future<void> setShuffle(bool enabled) async {
    if (_disposed) return;
    _shuffle = enabled;
    _queue = enabled ? _queue.shuffled(Random()) : _queue.unshuffled();
    _emit();
  }

  @override
  Future<void> setVolume(double volume) async {
    if (_disposed) return;
    _volume = volume.clamp(0.01, 1.4);
    _emit();
  }

  @override
  Future<void> setSpeed(double speed) async {
    if (_disposed) return;
    _speed = speed.clamp(0.5, 2.0);
    _emit();
  }

  @override
  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _cancelTimer();
    await _states.close();
  }

  void _moveTo(int index) {
    _queue = _queue.copyWith(currentIndex: index);
    _duration = _queue.currentTrack?.duration;
    _position = Duration.zero;
    _isCompleted = false;
    _isPlaying = true;
    _emit();
    _startTimerIfPlaying();
  }

  void _startTimerIfPlaying() {
    _cancelTimer();
    if (_disposed || !_isPlaying || _queue.currentTrack == null) return;
    _timer = Timer.periodic(tickInterval, (_) => _tick());
  }

  void _cancelTimer() {
    _timer?.cancel();
    _timer = null;
  }

  void _tick() {
    if (_disposed || !_isPlaying) return;

    final step = Duration(
      microseconds: (tickInterval.inMicroseconds * _speed).round(),
    );
    final next = _position + step;
    final duration = _duration;

    if (duration == null) {
      _position = next;
      _emit();
      return;
    }

    if (next < duration) {
      _position = next;
      _emit();
      return;
    }

    if (_repeat == RepeatMode.one) {
      _position = Duration.zero;
      _emit();
      return;
    }

    final target = _queue.nextIndex(repeatMode: _repeat);
    if (target == null) {
      _position = duration;
      _isPlaying = false;
      _isCompleted = true;
      _cancelTimer();
      _emit();
      return;
    }

    _queue = _queue.copyWith(currentIndex: target);
    _duration = _queue.currentTrack?.duration;
    _position = Duration.zero;
    _isCompleted = false;
    _emit();
  }

  void _emit() {
    if (_disposed) return;
    _state = PlaybackState(
      isPlaying: _isPlaying,
      isBuffering: false,
      isCompleted: _isCompleted,
      position: _position,
      duration: _duration,
      currentTrack: _queue.currentTrack,
      repeatMode: _repeat,
      shuffleEnabled: _shuffle,
      hasNext: _queue.nextIndex(repeatMode: _repeat) != null,
      hasPrevious: _queue.previousIndex(repeatMode: _repeat) != null,
      volume: _volume,
      speed: _speed,
    );
    _states.add(_state);
  }
}
