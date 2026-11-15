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
import 'package:drift_flutter/drift_flutter.dart';

import 'package:flind_player/data/database/app_database.dart';

/// The drift database name used by the dev web preview.
///
/// Kept in one place so the opener and the reset action can never disagree.
const String previewDatabaseName = 'flind_preview';

/// The wasm module served from `web/`.
final Uri previewSqlite3WasmUri = Uri.parse('sqlite3.wasm');

/// The drift worker served from `web/`.
final Uri previewDriftWorkerUri = Uri.parse('drift_worker.js');

/// Opens the dev-only preview database.
///
/// Unlike the production `AppDatabase()`, this passes [DriftWebOptions]: without
/// them drift_flutter throws on the web. The database is stored by drift in
/// OPFS or IndexedDB, depending on what the browser supports.
AppDatabase openPreviewDatabase() {
  return AppDatabase(
    driftDatabase(
      name: previewDatabaseName,
      web: DriftWebOptions(
        sqlite3Wasm: previewSqlite3WasmUri,
        driftWorker: previewDriftWorkerUri,
      ),
    ),
  );
}

/// Deletes the persisted preview database and every storage copy drift found.
///
/// The caller must close [database] first; otherwise a worker may still hold
/// the file/IndexedDB handle. The dev panel reloads the page right after this
/// so the next boot seeds a fresh database.
Future<void> resetPreviewDatabase(AppDatabase database) async {
  await database.close();

  final probe = await WasmDatabase.probe(
    databaseName: previewDatabaseName,
    sqlite3Uri: previewSqlite3WasmUri,
    driftWorkerUri: previewDriftWorkerUri,
  );
  for (final existing in probe.existingDatabases) {
    await probe.deleteDatabase(existing);
  }
}
