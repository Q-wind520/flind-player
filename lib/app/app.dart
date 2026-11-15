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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:flind_player/app/app_scroll_behavior.dart';
import 'package:flind_player/app/l10n.dart';
import 'package:flind_player/app/language.dart';
import 'package:flind_player/app/system_ui_overlay.dart';
import 'package:flind_player/app/theme/app_theme.dart';
import 'package:flind_player/app/theme/app_tokens.dart';
import 'package:flind_player/app/theme_color.dart';
import 'package:flind_player/app/theme_mode.dart';
import 'package:flind_player/core/models/app_language.dart';
import 'package:flind_player/core/models/app_theme_color.dart';
import 'package:flind_player/core/models/app_theme_mode.dart';
import 'package:flind_player/data/providers/auth_providers.dart';
import 'package:flind_player/data/providers/cover_providers.dart';
import 'package:flind_player/features/home/home_shell.dart';
import 'package:flind_player/l10n/app_localizations.dart';
import 'package:flind_player/platform/permissions/permission_providers.dart';

/// Root application widget.
class FlindApp extends ConsumerWidget {
  const FlindApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Keep the queue cover-prefetch coordinator alive for the whole session.
    ref.watch(coverPrefetchCoordinatorProvider);
    // Hydrate the account cookie jar before the first playback request so a
    // stored login is used without opening Settings first.
    ref.watch(authControllerProvider);
    ref.listen(authControllerProvider, (previous, next) {
      if (previous?.hasValue == true || !next.hasValue) return;
      unawaited(ref.read(authControllerProvider.notifier).validateStale());
    });

    return const FlindAppShell(
      home: StartupPermissionScope(child: HomeShell()),
    );
  }
}

/// The application's [MaterialApp] shell.
///
/// Split out of [FlindApp] so the dev web preview can boot the real screens
/// with preview-only startup behavior (no cover prefetch, no auth validation)
/// and an extra overlay for its inspector panel.
class FlindAppShell extends ConsumerWidget {
  const FlindAppShell({
    super.key,
    required this.home,
    this.overlayBuilder,
  });

  /// The first route, typically the app shell or a preview wrapper.
  final Widget home;

  /// Wraps the themed app content, e.g. to mount a dev-only overlay.
  final Widget Function(BuildContext context, Widget child)? overlayBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final language = ref.watch(appLanguageProvider).value ?? AppLanguage.system;
    final themeMode =
        ref.watch(appThemeModeProvider).value ?? AppThemeMode.system;
    final themeColor =
        ref.watch(appThemeColorProvider).value ?? AppThemeColor.defaults;
    return MaterialApp(
      locale: localeForAppLanguage(language),
      onGenerateTitle: (context) => AppLocalizations.of(context).appName,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: appSupportedLocales,
      theme: AppTheme.light(themeColor.toColor()),
      darkTheme: AppTheme.dark(themeColor.toColor()),
      themeMode: themeModeForAppThemeMode(themeMode),
      // A theme-colour / brightness change cross-fades instead of snapping.
      themeAnimationDuration: AppMotion.standard,
      // Lets the mouse/trackpad drag scrollables (e.g. the library's section
      // pager) on desktop, where Flutter's default behaviour excludes them.
      scrollBehavior: const AppScrollBehavior(),
      debugShowCheckedModeBanner: false,
      // Transparent system bars whose icons follow the theme, so the top
      // SafeArea inset stays flush with the app surface on Android.
      builder: (context, child) {
        final content = AppSystemUiOverlay(
          child: child ?? const SizedBox.shrink(),
        );
        final overlay = overlayBuilder;
        return overlay == null ? content : overlay(context, content);
      },
      home: home,
    );
  }
}
