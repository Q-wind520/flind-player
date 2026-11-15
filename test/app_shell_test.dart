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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:flind_player/app/app.dart';
import 'package:flind_player/app/system_ui_overlay.dart';

void main() {
  testWidgets(
    'FlindAppShell renders home and wraps it with the overlay builder',
    (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      await tester.pumpWidget(
        ProviderScope(
          child: FlindAppShell(
            home: const Scaffold(body: Text('shell-home')),
            overlayBuilder: (context, child) => Stack(
              children: [
                child,
                const Positioned(top: 0, child: Text('shell-overlay')),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('shell-home'), findsOneWidget);
      expect(find.text('shell-overlay'), findsOneWidget);
      expect(find.byType(AppSystemUiOverlay), findsOneWidget);
    },
  );
}
