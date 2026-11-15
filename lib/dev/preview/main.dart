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
import 'dart:js_interop';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flind_player/core/models/playback_queue.dart';
import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/data/providers/persistence_providers.dart';
import 'package:flind_player/dev/preview/preview_app.dart';
import 'package:flind_player/dev/preview/preview_database.dart';
import 'package:flind_player/dev/preview/preview_fixtures.dart';
import 'package:flind_player/dev/preview/preview_overrides.dart';
import 'package:flind_player/dev/preview/preview_panel.dart';
import 'package:flind_player/dev/preview/preview_playback_controller.dart';
import 'package:flind_player/dev/preview/preview_seed.dart';
import 'package:flind_player/dev/preview/preview_sources.dart';

@JS('location.reload')
external void _reloadPage();

/// The dev-only web preview entrypoint.
///
/// Run with:
/// `flutter run -d web-server --web-port 8080 --no-web-resources-cdn \
///  -t lib/dev/preview/main.dart`
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const PreviewBootstrap());
}

class PreviewBootstrap extends StatefulWidget {
  const PreviewBootstrap({super.key});

  @override
  State<PreviewBootstrap> createState() => _PreviewBootstrapState();
}

class _PreviewBootstrapState extends State<PreviewBootstrap> {
  AppDatabase? _database;
  ProviderContainer? _container;
  Object? _error;
  StackTrace? _stackTrace;

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    AppDatabase? database;
    try {
      database = openPreviewDatabase();
      await seedPreviewData(database);

      final playback = PreviewPlaybackController();
      final sources = <PreviewMusicSource>[
        PreviewMusicSource(
          id: 'bilibili',
          tracks: PreviewFixtures.tracks,
          lrcByUri: <String, String>{
            PreviewFixtures.tracks.first.uri: PreviewFixtures.lyricsLrc,
          },
        ),
        PreviewMusicSource(id: 'netease', tracks: PreviewFixtures.tracks),
      ];

      final container = ProviderContainer(
        overrides: buildPreviewOverrides(
          database: database,
          playback: playback,
          sources: sources,
        ),
      );
      container.read(playbackStatsTrackerProvider).start();

      final queueTracks = PreviewFixtures.tracks
          .take(12)
          .toList(growable: false);
      await playback.playQueue(
        PlaybackQueue(
          tracks: queueTracks,
          currentIndex: 0,
          originalOrder: List<int>.generate(queueTracks.length, (i) => i),
        ),
        autoPlay: false,
      );

      if (!mounted) {
        container.dispose();
        await database.close();
        return;
      }
      setState(() {
        _database = database;
        _container = container;
      });
    } catch (error, stackTrace) {
      if (database != null) {
        await database.close();
      }
      if (!mounted) return;
      setState(() {
        _error = error;
        _stackTrace = stackTrace;
      });
    }
  }

  @override
  void dispose() {
    _container?.dispose();
    _database?.close();
    super.dispose();
  }

  Future<void> _reset() async {
    final database = _database;
    if (database == null) return;
    await resetPreviewDatabase(database);
    _reloadPage();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    if (error != null) {
      return _PreviewMessage(
        title: 'Preview failed to start',
        message: '$error\n\n${_stackTrace ?? ''}',
      );
    }

    final container = _container;
    if (container == null) {
      return const _PreviewMessage(
        title: 'Starting preview…',
        message: 'Opening the seeded preview database.',
        loading: true,
      );
    }

    return UncontrolledProviderScope(
      container: container,
      child: PreviewApp(
        overlay: PreviewPanel(onReset: _reset),
      ),
    );
  }
}

class _PreviewMessage extends StatelessWidget {
  const _PreviewMessage({
    required this.title,
    required this.message,
    this.loading = false,
  });

  final String title;
  final String message;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (loading) ...[
                    const CircularProgressIndicator(),
                    const SizedBox(height: 24),
                  ],
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  SelectableText(message, textAlign: TextAlign.center),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
