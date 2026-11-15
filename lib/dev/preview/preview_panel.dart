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
import 'package:flutter/services.dart';

/// A one-line, copyable description of the selected widget.
///
/// Creation locations are intentionally not required: Flutter web often lacks
/// them. The runtime type is enough for a developer (or an agent) to grep the
/// codebase, and the creator chain disambiguates repeated widgets.
String describeInspectorSelection(Element element) {
  final widget = element.widget;
  final buffer = StringBuffer(widget.runtimeType.toString());
  final key = widget.key;
  if (key != null) buffer.write('  key=$key');
  buffer.write('\n${element.debugGetCreatorChain(6)}');
  return buffer.toString();
}

/// The dev-only panel that toggles Flutter's widget inspector and copies the
/// selected widget's identity.
///
/// It is mounted by the preview's `overlayBuilder`, above every route. The
/// [onReset] callback deletes the persisted preview database and reloads; the
/// panel itself stays free of web-only imports so it is widget-testable.
class PreviewPanel extends StatefulWidget {
  const PreviewPanel({super.key, required this.onReset});

  final Future<void> Function() onReset;

  @override
  State<PreviewPanel> createState() => _PreviewPanelState();
}

class _PreviewPanelState extends State<PreviewPanel> {
  bool _expanded = false;

  void _toggleExpanded() => setState(() => _expanded = !_expanded);

  void _setInspector(bool enabled) {
    WidgetsBinding.instance.debugShowWidgetInspectorOverrideNotifier.value =
        enabled;
    setState(() {});
  }

  Future<void> _copySelection(Element element) async {
    await Clipboard.setData(ClipboardData(text: describeInspectorSelection(element)));
    if (!mounted) return;
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      const SnackBar(content: Text('Widget description copied')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Align(
      alignment: Alignment.bottomLeft,
      child: Padding(
        padding: const EdgeInsets.only(left: 12, bottom: 96),
        child: _expanded
            ? _buildExpanded(theme)
            : _buildPill(theme),
      ),
    );
  }

  Widget _buildPill(ThemeData theme) {
    return Material(
      color: theme.colorScheme.inverseSurface,
      borderRadius: BorderRadius.circular(20),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: _toggleExpanded,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.bug_report_outlined,
                size: 16,
                color: theme.colorScheme.onInverseSurface,
              ),
              const SizedBox(width: 6),
              Text(
                'DEV',
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onInverseSurface,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildExpanded(ThemeData theme) {
    final selection = WidgetInspectorService.instance.selection;
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 340),
      child: Material(
        color: theme.colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        elevation: 8,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.bug_report_outlined,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Preview tools',
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Collapse',
                    icon: const Icon(Icons.close, size: 18),
                    onPressed: _toggleExpanded,
                  ),
                ],
              ),
              SwitchListTile(
                key: const Key('preview-inspector-switch'),
                contentPadding: EdgeInsets.zero,
                dense: true,
                title: const Text('Inspect widgets'),
                subtitle: const Text(
                  'Click a widget to identify it. Use the inspector’s exit '
                  'button to leave select mode.',
                ),
                value: WidgetsBinding
                    .instance
                    .debugShowWidgetInspectorOverrideNotifier
                    .value,
                onChanged: _setInspector,
              ),
              const Divider(height: 16),
              ListenableBuilder(
                listenable: selection,
                builder: (context, _) {
                  final element = selection.currentElement;
                  if (element == null) {
                    return Text(
                      'Click a widget to inspect',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    );
                  }
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SelectableText(
                        describeInspectorSelection(element),
                        style: theme.textTheme.bodySmall?.copyWith(
                          fontFamily: 'monospace',
                        ),
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton.icon(
                          key: const Key('preview-copy'),
                          onPressed: () => _copySelection(element),
                          icon: const Icon(Icons.copy, size: 16),
                          label: const Text('Copy'),
                        ),
                      ),
                    ],
                  );
                },
              ),
              const Divider(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  key: const Key('preview-reset'),
                  onPressed: () => widget.onReset(),
                  icon: const Icon(Icons.restart_alt, size: 16),
                  label: const Text('Reset preview data'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
