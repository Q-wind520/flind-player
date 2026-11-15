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

import 'package:drift/wasm.dart';
import 'package:flutter/material.dart';

import 'package:flind_player/data/database/app_database.dart';
import 'package:flind_player/dev/preview/preview_database.dart';

/// Throwaway entrypoint that proves drift's wasm build can open the production
/// schema (including its FTS5 index) in Firefox. Replaced by the real preview
/// app once the spike is green.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SpikeApp());
}

/// Renders before the database is touched, so a hanging worker shows as
/// "running" instead of a blank white page.
class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        body: SafeArea(
          child: FutureBuilder<String>(
            future: _runSpike(),
            builder: (context, snapshot) {
              final text = switch (snapshot) {
                AsyncSnapshot(hasError: true) =>
                  'spike failed: ${snapshot.error}\n${snapshot.stackTrace}',
                AsyncSnapshot(hasData: true) => snapshot.data!,
                _ => 'running…',
              };
              return Padding(
                padding: const EdgeInsets.all(24),
                child: SelectableText(text),
              );
            },
          ),
        ),
      ),
    );
  }
}

Future<String> _runSpike() async {
  final db = openPreviewDatabase();
  try {
    return await _probe(db).timeout(const Duration(seconds: 25));
  } finally {
    await db.close();
  }
}

Future<String> _probe(AppDatabase db) async {
  await db.customSelect('SELECT 1').get();

  final now = DateTime.now().millisecondsSinceEpoch;
  await db
      .into(db.tracks)
      .insert(
        TracksCompanion.insert(
          source: 'bilibili',
          sourceTrackId: 'BV1spike:1',
          uri: 'bilibili:BV1spike:1',
          title: 'Spike Track',
          createdAt: now,
          updatedAt: now,
        ),
      );

  final rows = await db
      .customSelect("SELECT rowid FROM tracks_fts WHERE tracks_fts MATCH 'spike'")
      .get();

  final probe = await WasmDatabase.probe(
    databaseName: previewDatabaseName,
    sqlite3Uri: previewSqlite3WasmUri,
    driftWorkerUri: previewDriftWorkerUri,
  );

  return 'spike: ${rows.length} row\n'
      'storages: ${probe.availableStorages}\n'
      'missing: ${probe.missingFeatures}';
}
