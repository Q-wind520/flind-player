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
import 'package:flutter_test/flutter_test.dart';

import 'package:flind_player/dev/preview/preview_panel.dart';

void main() {
  setUp(() {
    WidgetInspectorService.instance.selection.currentElement = null;
    WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
        false;
  });

  tearDown(() {
    WidgetInspectorService.instance.selection.currentElement = null;
    WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
        false;
  });

  testWidgets('the panel expands and exposes the inspector controls', (
    tester,
  ) async {
    var resets = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Stack(
            children: [
              const SizedBox.expand(),
              PreviewPanel(
                onReset: () async {
                  resets++;
                },
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('DEV'), findsOneWidget);
    await tester.tap(find.text('DEV'));
    await tester.pumpAndSettle();

    expect(find.text('Preview tools'), findsOneWidget);
    expect(find.text('Inspect widgets'), findsOneWidget);
    expect(find.text('Click a widget to inspect'), findsOneWidget);

    await tester.tap(find.byKey(const Key('preview-inspector-switch')));
    await tester.pumpAndSettle();
    expect(
      WidgetsBinding
          .instance
          .debugShowWidgetInspectorOverrideNotifier
          .value,
      isTrue,
    );

    // Select mode intercepts every tap, including the panel's own buttons.
    // The real UI exits it with the inspector's own close button; the test
    // flips the same notifier directly.
    WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
        false;
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('preview-reset')));
    await tester.pumpAndSettle();
    expect(resets, 1);
  });

  testWidgets('describeInspectorSelection names the type, key and chain', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Text('hello', key: Key('greeting')),
      ),
    );

    final element = tester.element(find.text('hello'));
    final description = describeInspectorSelection(element);

    expect(description, contains('Text'));
    expect(description, contains('greeting'));
    expect(description, contains('\n'));
  });
}
