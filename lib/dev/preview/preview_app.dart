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

import 'package:flind_player/app/app.dart';
import 'package:flind_player/features/home/home_shell.dart';

/// The preview's root: the real home shell inside the real app theme.
class PreviewApp extends StatelessWidget {
  const PreviewApp({super.key, this.overlay});

  /// An optional dev-only widget mounted above every route (the inspector
  /// panel). Production code never supplies one.
  final Widget? overlay;

  @override
  Widget build(BuildContext context) {
    final devOverlay = overlay;
    return FlindAppShell(
      home: const HomeShell(),
      overlayBuilder: devOverlay == null
          ? null
          : (context, child) => Stack(
              children: [child, devOverlay],
            ),
    );
  }
}
